(ns bad-boundary
  "Planted negative test fixture. Every form below must be caught by
   clj-kondo (.clj-kondo/config.edn + hooks) or scripts/sast_boundary_check.bb."
  (:require [clj-yaml.core :as yaml]
            [clojure.java.shell :as shell])
  (:import [java.beans XMLDecoder]
           [java.io ByteArrayInputStream ObjectInputStream OutputStreamWriter]
           [javax.script ScriptEngineManager]
           [javax.xml.parsers SAXParserFactory]
           [org.yaml.snakeyaml Yaml]))

;; Expected: clj-kondo (:discouraged-var clojure.core/read-string)
(defn bad-read [s]
  (read-string s))

;; Expected: clj-kondo (:discouraged-var + :security/shell-interp) + bb (shell-interp)
(defn bad-shell [cmd]
  (shell/sh "bash" "-c" cmd))

;; Expected: bb (wildcard-bind)
(def bad-server-cfg {:host "0.0.0.0" :port 8080})

;; Expected: bb (unchecked-stdout)
(defn bad-stdout []
  (OutputStreamWriter. System/out))

;; Expected: clj-kondo (:discouraged-var clojure.core/eval)
(defn bad-eval [form]
  (eval form))

;; Expected: clj-kondo (:discouraged-java-method Runtime/getRuntime)
(defn bad-runtime []
  (.exec (Runtime/getRuntime) "id"))

;; Expected: clj-kondo (:discouraged-java-method SAXParserFactory/newInstance)
(defn bad-xml-factory []
  (SAXParserFactory/newInstance))

;; Expected: clj-kondo (:discouraged-java-method System/exit)
(defn bad-exit []
  (System/exit 1))

;; Expected: clj-kondo (:security/unsafe-yaml hook) + bb (unsafe-yaml-opt)
(defn bad-clj-yaml [s]
  (yaml/parse-string s :unsafe true))

(def bad-yaml-opts {:unsafe true})

;; Expected: bb via clj-kondo :java-class-usages (unsafe-java-deser)
(defn bad-object-stream [^bytes bs]
  (with-open [ois (ObjectInputStream. (ByteArrayInputStream. bs))]
    (.readObject ois)))

;; Also catches `(new ClassName ...)` form with zero regex
(defn bad-xml-decoder [^bytes bs]
  (with-open [dec (new XMLDecoder (ByteArrayInputStream. bs))]
    (.readObject dec)))

;; Expected: bb via clj-kondo :java-class-usages (unsafe-snakeyaml)
(defn bad-snakeyaml [s]
  (.load (Yaml.) s))

;; Expected: bb via clj-kondo :java-class-usages (direct-process-builder)
(defn bad-process-builder []
  (.start (ProcessBuilder. ["id"])))

;; Expected: bb via clj-kondo :java-class-usages (script-engine-eval)
(defn bad-script-engine [code]
  (let [engine (.getEngineByName (ScriptEngineManager.) "js")]
    (.eval engine code)))

;; Expected: bb (banned-kondo-ignore) via rewrite-clj.zip/next*
#_{:clj-kondo/ignore [:discouraged-var]}
(defn sneaked-eval [x]
  (eval x))
