#!/usr/bin/env bb
(ns check-trivyignore
  (:require [babashka.cli :as cli]
            [babashka.fs :as fs]
            [clj-yaml.core :as yaml]
            [clojure.string :as str])
  (:import [java.time Instant LocalDate ZoneOffset]
           [java.util Date]))

(def cli-spec
  {:file     {:desc "Path to .trivyignore.yaml" :default ".trivyignore.yaml"}
   :max-days {:desc "Maximum allowed suppression window in days" :coerce :int :default 90}})

(def ^:private sections
  [:vulnerabilities :misconfigurations :secrets :licenses])

(defn- parse-expiry [v]
  (cond
    (nil? v)                nil
    (instance? LocalDate v) v
    (instance? Instant v)   (.toLocalDate (.atZone ^Instant v ZoneOffset/UTC))
    (instance? Date v)      (.toLocalDate (.atZone (.toInstant ^Date v) ZoneOffset/UTC))
    (string? v)             (try
                              (LocalDate/parse (subs (str/trim v) 0 10))
                              (catch Exception _ ::invalid))
    :else                   ::invalid))

(defn- validate-entry [today max-date section {:keys [id statement expired_at]}]
  (let [label (str (name section) "/" (or id "<missing-id>"))
        exp   (parse-expiry expired_at)]
    (cond-> []
      (str/blank? (str id))
      (conj (format "%s: missing required 'id'." label))

      (str/blank? (str statement))
      (conj (format "%s: missing required 'statement' (justification / ticket)." label))

      (nil? exp)
      (conj (format "%s: missing required 'expired_at' (permanent ignores are banned)." label))

      (= ::invalid exp)
      (conj (format "%s: unparseable 'expired_at' value %s (use YYYY-MM-DD)." label (pr-str expired_at)))

      (and (instance? LocalDate exp) (.isBefore ^LocalDate exp today))
      (conj (format "%s: suppression expired on %s - remove or renew with review." label exp))

      (and (instance? LocalDate exp) (.isAfter ^LocalDate exp max-date))
      (conj (format "%s: 'expired_at' (%s) exceeds max window (%s)." label exp max-date)))))

(defn -main [& raw-args]
  (let [{:keys [file max-days]} (cli/parse-opts raw-args {:spec cli-spec})
        legacy (fs/path (or (fs/parent file) ".") ".trivyignore")]
    (when (fs/exists? legacy)
      (binding [*out* *err*]
        (println "FAIL: legacy plain-text .trivyignore is banned. Use .trivyignore.yaml with expired_at and statement."))
      (System/exit 1))

    (when-not (fs/exists? file)
      (println "OK: no .trivyignore.yaml present.")
      (System/exit 0))

    (let [doc      (yaml/parse-string (slurp file))
          today    (LocalDate/now ZoneOffset/UTC)
          max-date (.plusDays today max-days)
          errors   (for [sec   sections
                         entry (get doc sec)
                         err   (validate-entry today max-date sec entry)]
                     err)]
      (if (seq errors)
        (do (binding [*out* *err*]
              (doseq [e errors] (println (str "FAIL: " e))))
            (System/exit 1))
        (do (println (format "OK: %s valid (all suppressions justified and within %d days)." file max-days))
            (System/exit 0))))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
