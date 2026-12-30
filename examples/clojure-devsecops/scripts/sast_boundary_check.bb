#!/usr/bin/env bb
(ns sast-boundary-check
  (:require [babashka.fs :as fs]
            [babashka.process :as p]
            [clojure.edn :as edn]
            [rewrite-clj.node :as n]
            [rewrite-clj.zip :as z]))

(def banned-jvm-classes
  {'java.io.ObjectInputStream
   {:id "unsafe-java-deser" :cwe "CWE-502"
    :msg "Unsafe Java deserialization (ObjectInputStream). Use JSON/EDN/Transit with schema validation."}
   'java.beans.XMLDecoder
   {:id "unsafe-java-deser" :cwe "CWE-502"
    :msg "Unsafe Java deserialization (XMLDecoder). Arbitrary code execution risk."}
   'java.rmi.MarshalledObject
   {:id "unsafe-java-deser" :cwe "CWE-502"
    :msg "Unsafe Java deserialization (MarshalledObject)."}
   'com.thoughtworks.xstream.XStream
   {:id "unsafe-java-deser" :cwe "CWE-502"
    :msg "Unsafe Java deserialization (XStream)."}
   'org.yaml.snakeyaml.Yaml
   {:id "unsafe-snakeyaml" :cwe "CWE-502"
    :msg "Direct SnakeYAML usage (CVE-2022-1471). Use clj-yaml defaults (SafeConstructor)."}
   'org.yaml.snakeyaml.constructor.Constructor
   {:id "unsafe-snakeyaml" :cwe "CWE-502"
    :msg "Unsafe SnakeYAML Constructor (CVE-2022-1471)."}
   'java.lang.ProcessBuilder
   {:id "direct-process-builder" :cwe "CWE-78"
    :msg "Direct ProcessBuilder usage. Route process spawning through an audited wrapper."}
   'javax.script.ScriptEngineManager
   {:id "script-engine-eval" :cwe "CWE-94"
    :msg "Dynamic JVM ScriptEngine usage (code injection risk)."}})

(def protected-kondo-linters
  #{:discouraged-var
    :discouraged-namespace
    :discouraged-java-method
    :security/unsafe-yaml
    :security/shell-interp})

(def shell-pairs
  #{["sh" "-c"] ["bash" "-c"] ["zsh" "-c"] ["dash" "-c"]
    ["cmd" "/c"] ["cmd.exe" "/c"]})

(def clj-exts #{"clj" "cljc" "bb"})

(defn collect-files [paths]
  (->> paths
       (mapcat (fn [path]
                 (cond
                   (fs/regular-file? path) [(str path)]
                   (fs/directory? path)    (->> (fs/glob path "**.{clj,cljc,bb}")
                                                (map str)
                                                sort)
                   :else [])))
       (filter #(contains? clj-exts (fs/extension %)))
       distinct
       vec))

;; --- Layer A: clj-kondo AST java-class-usages ---

(defn scan-java-classes [paths allow-wrappers]
  (let [cfg  (pr-str {:output   {:format :edn}
                      :analysis {:java-class-usages true}})
        proc (apply p/sh "clj-kondo" "--config" cfg "--lint" paths)
        data (edn/read-string (:out proc))]
    (->> (get-in data [:analysis :java-class-usages])
         (remove :import)
         (keep (fn [{:keys [class filename row]}]
                 (when-let [{:keys [id cwe msg]} (get banned-jvm-classes (symbol (str class)))]
                   (when-not (and (= id "direct-process-builder")
                                  (some #(clojure.string/ends-with? (str filename) %) allow-wrappers))
                     {:file filename :line row :id id :cwe cwe :msg msg})))))))

;; --- Layer B: rewrite-clj AST boundary checks ---

(defn safe-sexpr [loc]
  (when (z/sexpr-able? loc)
    (try (z/sexpr loc) (catch Exception _ ::unreadable))))

(defn scan-rewrite-ast [file]
  (loop [loc      (z/of-file file {:track-position? true})
         findings []]
    (if (or (nil? loc) (z/end? loc))
      findings
      (let [form    (safe-sexpr loc)
            [row _] (z/position loc)
            new-hits
            (cond-> []
              (and (string? form) (#{"0.0.0.0" "::"} form))
              (conj {:file file :line row :id "wildcard-bind" :cwe "CWE-668"
                     :msg "Wildcard network bind detected. Bind to 127.0.0.1 or inject via config."})

              (and (list? form)
                   (#{'OutputStreamWriter. 'java.io.OutputStreamWriter.} (first form))
                   (some #{'System/out 'java.lang.System/out} (rest form)))
              (conj {:file file :line row :id "unchecked-stdout" :cwe "CWE-252"
                     :msg "Unchecked OutputStreamWriter on System/out can silently swallow EPIPE."})

              (and (or (list? form) (vector? form))
                   (some shell-pairs (partition 2 1 form)))
              (conj {:file file :line row :id "shell-interp" :cwe "CWE-78"
                     :msg "Shell interpreter invocation (-c / /c). Pass an explicit argument vector."})

              (and (map? form) (true? (:unsafe form)))
              (conj {:file file :line row :id "unsafe-yaml-opt" :cwe "CWE-502"
                     :msg "Map contains :unsafe true (disables SnakeYAML SafeConstructor)."}))]
        (recur (z/next loc) (into findings new-hits))))))

;; --- Layer C: inline :clj-kondo/ignore bypass scanner (uses z/next* to visit #_ discard nodes) ---

(defn- extract-kondo-ignore
  "Extract the :clj-kondo/ignore value from an :uneval (#_{...}) or :meta (^{...}) node."
  [node]
  (when (#{:uneval :meta} (n/tag node))
    (when-let [first-child (first (remove n/whitespace-or-comment? (n/children node)))]
      (when (= :map (n/tag first-child))
        (let [m (try (n/sexpr first-child) (catch Exception _ nil))]
          (when (and (map? m) (contains? m :clj-kondo/ignore))
            (:clj-kondo/ignore m)))))))

(defn scan-banned-kondo-ignores [file]
  (loop [loc      (z/of-file* file {:track-position? true})
         findings []]
    (if (or (nil? loc) (z/end? loc))
      findings
      (let [ig-val  (extract-kondo-ignore (z/node loc))
            [row _] (z/position loc)
            hit
            (cond
              (true? ig-val)
              {:file file :line row :id "banned-kondo-ignore" :cwe "CWE-693"
               :msg "Blanket :clj-kondo/ignore true is banned (silences security linters)."}

              (and (coll? ig-val) (some protected-kondo-linters ig-val))
              {:file file :line row :id "banned-kondo-ignore" :cwe "CWE-693"
               :msg (format "Inline :clj-kondo/ignore on protected security linter(s): %s. Use audited :config-in-ns instead."
                            (vec (filter protected-kondo-linters ig-val)))}

              :else nil)]
        (recur (z/next* loc) (cond-> findings hit (conj hit)))))))

;; --- Entrypoint ---

(defn- parse-args [args]
  (loop [xs args allow-wrappers [] paths []]
    (if (empty? xs)
      {:allow-wrappers allow-wrappers :paths paths}
      (if (= "--allow-wrapper" (first xs))
        (recur (drop 2 xs) (conj allow-wrappers (second xs)) paths)
        (recur (rest xs) allow-wrappers (conj paths (first xs)))))))

(defn -main [& raw-args]
  (let [{:keys [allow-wrappers paths]} (parse-args raw-args)]
    (when (empty? paths)
      (binding [*out* *err*]
        (println "Usage: bb scripts/sast_boundary_check.bb [--allow-wrapper <path-suffix>] <path> [paths...]"))
      (System/exit 2))
    (let [files (collect-files paths)]
      (when (empty? files)
        (binding [*out* *err*]
          (println "ERROR: 0 Clojure files scanned (fail-closed)."))
        (System/exit 2))
      (let [findings (->> (concat (scan-java-classes paths allow-wrappers)
                                  (mapcat scan-rewrite-ast files)
                                  (mapcat scan-banned-kondo-ignores files))
                          (sort-by (juxt :file :line :id)))]
        (doseq [{:keys [file line id cwe msg]} findings]
          (println (format "%s:%d: [%s] (%s) %s" file line id cwe msg)))
        (flush)
        (if (seq findings)
          (do (binding [*out* *err*]
                (println (format "FAIL: %d boundary finding(s) across %d file(s)."
                                 (count findings) (count files)))
                (flush))
              (System/exit 1))
          (do (println (format "OK: 0 findings across %d file(s)." (count files)))
              (flush)
              (System/exit 0)))))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
