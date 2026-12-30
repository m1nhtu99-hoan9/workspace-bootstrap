#!/usr/bin/env bb
(ns sca-sbom-gate
  (:require [babashka.cli :as cli]
            [babashka.fs :as fs]
            [babashka.process :as p]
            [cheshire.core :as json]
            [clojure.string :as str]))

(def cli-spec
  {:project-dir    {:desc "Directory containing deps.edn"
                    :default "."}
   :aliases        {:desc "Clojure deps.edn aliases (e.g. :ext-http:ext-routing)"
                    :default ""}
   :out-dir        {:desc "Output directory for bom.cdx.json and trivy.sarif"
                    :default "out-sca"}
   :sarif-sev      {:desc "Severities included in SARIF report"
                    :default "HIGH,CRITICAL"}
   :fail-sev       {:desc "Severities that fail the build (empty string disables blocking)"
                    :default "CRITICAL"}
   :ignore-unfixed {:desc "Ignore vulnerabilities without an upstream fix on the blocking gate"
                    :coerce :boolean
                    :default true}
   :trivy-bin      {:desc "Path to trivy binary"
                    :default "trivy"}})

(defn- fail! [code msg]
  (binding [*out* *err*]
    (println (str "ERROR: " msg)))
  (System/exit code))

(defn- resolve-jars [project-dir aliases]
  (let [cmd  (cond-> ["clojure"]
               (not (str/blank? aliases)) (conj (str "-A" aliases))
               true (conj "-Spath"))
        proc (apply p/sh {:dir project-dir} cmd)]
    (when-not (zero? (:exit proc))
      (fail! 2 (str "clojure -Spath failed:\n" (:err proc))))
    (->> (str/split (str/trim (:out proc))
                    (re-pattern (java.util.regex.Pattern/quote java.io.File/pathSeparator)))
         (filter #(and (str/ends-with? % ".jar") (fs/regular-file? %)))
         distinct
         vec)))

(defn- stage-jars! [jars stage-dir]
  (doseq [[idx jar] (map-indexed vector jars)]
    ;; Prefix with index so identically named JARs from different Maven groups never collide.
    (let [dest (fs/path stage-dir (format "%04d-%s" idx (fs/file-name jar)))]
      (fs/copy jar dest {:replace-existing true}))))

(defn- run-trivy! [trivy-bin args]
  (apply p/sh trivy-bin args))

(defn -main [& raw-args]
  (let [{:keys [project-dir aliases out-dir sarif-sev fail-sev ignore-unfixed trivy-bin]}
        (cli/parse-opts raw-args {:spec cli-spec})
        jars (resolve-jars project-dir aliases)]
    (when (empty? jars)
      (fail! 2 "Resolved 0 JARs from clojure -Spath (fail-closed)."))

    (fs/create-dirs out-dir)
    (let [bom-path   (str (fs/path out-dir "bom.cdx.json"))
          sarif-path (str (fs/path out-dir "trivy.sarif"))
          stage-dir  (fs/create-temp-dir {:prefix "sca-jars-"})]
      (try
        (stage-jars! jars stage-dir)

        ;; 1. Generate CycloneDX SBOM (rootfs scans staged JAR files directly)
        (let [sbom-res (run-trivy! trivy-bin ["rootfs"
                                              "--format" "cyclonedx"
                                              "--output" bom-path
                                              "--quiet"
                                              (str stage-dir)])]
          (when-not (zero? (:exit sbom-res))
            (fail! 2 (str "Trivy CycloneDX generation failed:\n" (:err sbom-res)))))

        ;; 2. Fail closed if SBOM has 0 components
        (let [bom        (json/parse-string (slurp bom-path) true)
              comp-count (count (:components bom))]
          (when (zero? comp-count)
            (fail! 2 (format "CycloneDX SBOM %s has 0 components (fail-closed)." bom-path)))
          (printf "SCA: staged %d JAR(s) -> %d CycloneDX component(s) (%s)%n"
                  (count jars) comp-count bom-path))

        ;; 3. Emit SARIF report (vuln + license) for GitHub Security tab
        (let [sarif-res (run-trivy! trivy-bin ["rootfs"
                                               "--scanners" "vuln,license"
                                               "--format" "sarif"
                                               "--severity" sarif-sev
                                               "--exit-code" "0"
                                               "--output" sarif-path
                                               "--quiet"
                                               (str stage-dir)])]
          (when-not (zero? (:exit sarif-res))
            (fail! 2 (str "Trivy SARIF generation failed:\n" (:err sarif-res))))
          (printf "SCA: wrote SARIF report (vuln,license %s) -> %s%n" sarif-sev sarif-path))

        ;; 4. Blocking CVE gate (CRITICAL + --ignore-unfixed by default)
        (when-not (str/blank? fail-sev)
          (let [gate-args (cond-> ["rootfs"
                                   "--scanners" "vuln"
                                   "--severity" fail-sev
                                   "--exit-code" "1"]
                            ignore-unfixed (conj "--ignore-unfixed")
                            true           (conj (str stage-dir)))
                gate-res  (run-trivy! trivy-bin gate-args)]
            (when-not (str/blank? (:out gate-res)) (print (:out gate-res)))
            (when-not (zero? (:exit gate-res))
              (binding [*out* *err*]
                (when-not (str/blank? (:err gate-res)) (println (:err gate-res)))
                (printf "FAIL: blocking %s vulnerabilities found.%n" fail-sev))
              (System/exit (:exit gate-res)))))

        (println "OK: SCA gate passed.")
        (finally
          (fs/delete-tree stage-dir))))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
