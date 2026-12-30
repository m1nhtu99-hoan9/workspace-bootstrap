#!/usr/bin/env bb
(ns hostile-boundary-gate
  (:require [babashka.cli :as cli]
            [babashka.fs :as fs]
            [babashka.process :as p]
            [clojure.string :as str])
  (:import [java.io IOException InputStream OutputStream]
           [java.util.concurrent TimeUnit]))

(def cli-spec
  {:jar           {:desc "Path to uberjar under test"
                   :default "target/app.jar"}
   :cwd           {:desc "Working directory for the uberjar"
                   :default "."}
   :happy-input   {:desc "Path to a valid JSONL payload file for control-happy-path and EPIPE"
                   :default "test-fixtures/happy_order.jsonl"}
   :epipe-pattern {:desc "Expected stderr substring/regex proving EPIPE was not swallowed"
                   :default "ERROR: Output stream failed"}
   :nesting-depth {:desc "JSON object nesting depth for deep-json-nesting probe"
                   :coerce :int
                   :default 2000}
   :timeout-ms    {:desc "Per-probe timeout in milliseconds"
                   :coerce :int
                   :default 15000}})

(defn- run-probe
  [{:keys [jar cwd stdin close-stdout? timeout-ms]}]
  (let [proc  (p/process ["java" "-jar" jar]
                         {:dir cwd :in :pipe :out :pipe :err :pipe})
        err-f (future (slurp (:err proc)))
        out-f (if close-stdout?
                (do (.close ^InputStream (:out proc))
                    (future ""))
                (future (slurp (:out proc))))]
    (try
      (with-open [in ^OutputStream (:in proc)]
        (when stdin
          (.write in (.getBytes ^String stdin "UTF-8"))
          (.flush in)))
      (catch IOException _
        ;; Child may exit early on EPIPE or parse error before draining stdin.
        nil))
    (let [^Process jproc (:proc proc)
          finished?      (.waitFor jproc timeout-ms TimeUnit/MILLISECONDS)]
      (when-not finished?
        (.destroyForcibly jproc)
        (throw (ex-info "Probe timed out" {:timeout-ms timeout-ms})))
      {:exit (.exitValue jproc)
       :out  @out-f
       :err  @err-f})))

(defn- deep-nested-json [depth]
  (str (apply str (repeat depth "{\"a\":"))
       "1"
       (apply str (repeat depth "}"))
       "\n"))

(defn- stack-overflow? [stderr]
  (boolean (re-find #"StackOverflowError" (or stderr ""))))

(defn- report! [probe-name passed? detail]
  (printf "[%s] %-22s %s%n" (if passed? "PASS" "FAIL") probe-name detail)
  passed?)

(defn -main [& raw-args]
  (let [{:keys [jar cwd happy-input epipe-pattern nesting-depth timeout-ms]}
        (cli/parse-opts raw-args {:spec cli-spec})
        jar-abs (str (fs/absolutize jar))]
    (when-not (fs/regular-file? jar-abs)
      (binding [*out* *err*]
        (printf "ERROR: uberjar not found: %s%n" jar-abs))
      (System/exit 2))
    (when-not (fs/regular-file? happy-input)
      (binding [*out* *err*]
        (printf "ERROR: happy-input fixture not found: %s%n" happy-input))
      (System/exit 2))

    (let [valid-payload (slurp happy-input)
          epipe-payload (apply str (repeat 2000 valid-payload))
          base-opts     {:jar jar-abs :cwd cwd :timeout-ms timeout-ms}

          ;; 1. Hard precondition: happy-path control MUST pass first
          ctrl          (run-probe (assoc base-opts :stdin valid-payload))
          ctrl-ok?      (and (zero? (:exit ctrl))
                             (not (str/blank? (:out ctrl))))]
      (report! "control-happy-path" ctrl-ok?
               (format "exit=%d stdout_bytes=%d stderr=%s"
                       (:exit ctrl) (count (:out ctrl)) (pr-str (str/trim (:err ctrl)))))
      (when-not ctrl-ok?
        (binding [*out* *err*]
          (println "ABORT: control-happy-path failed; refusing to run negative probes (prevents false-green)."))
        (System/exit 1))

      ;; 2. Negative probes
      (let [epipe-res   (run-probe (assoc base-opts :stdin epipe-payload :close-stdout? true))
            epipe-ok?   (and (= 1 (:exit epipe-res))
                             (boolean (re-find (re-pattern epipe-pattern) (:err epipe-res))))

            nest-res    (run-probe (assoc base-opts :stdin (deep-nested-json nesting-depth)))
            nest-so?    (stack-overflow? (:err nest-res))
            nest-ok?    (and (not (zero? (:exit nest-res))) (not nest-so?))

            mal-res     (run-probe (assoc base-opts :stdin "{\"order_id\":\"bad\",\"items\":[\n"))
            mal-so?     (stack-overflow? (:err mal-res))
            mal-ok?     (and (not (zero? (:exit mal-res)))
                             (not mal-so?)
                             (not (str/blank? (:err mal-res))))

            results     [(report! "closed-pipe-epipe" epipe-ok?
                                  (format "exit=%d stderr=%s"
                                          (:exit epipe-res) (pr-str (str/trim (:err epipe-res)))))
                         (report! "deep-json-nesting" nest-ok?
                                  (format "depth=%d exit=%d stack_overflow=%s"
                                          nesting-depth (:exit nest-res) nest-so?))
                         (report! "malformed-jsonl" mal-ok?
                                  (format "exit=%d stack_overflow=%s stderr=%s"
                                          (:exit mal-res) mal-so?
                                          (pr-str (first (str/split-lines (str/trim (:err mal-res)))))))]]
        (if (every? true? results)
          (do (println "OK: all hostile-boundary probes passed.")
              (System/exit 0))
          (do (binding [*out* *err*]
                (println "FAIL: one or more hostile-boundary probes failed."))
              (System/exit 1)))))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
