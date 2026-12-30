(ns hooks.security
  (:require [clj-kondo.hooks-api :as api]))

(defn- safe-sexpr [node]
  (try (api/sexpr node) (catch Exception _ ::unreadable)))

(defn check-yaml-parse
  "Flag (clj-yaml.core/parse-string s :unsafe true) or {:unsafe true}."
  [{:keys [node]}]
  (let [args  (map safe-sexpr (rest (:children node)))
        pairs (partition 2 1 args)]
    (when (or (some #(= [:unsafe true] %) pairs)
              (some #(and (map? %) (true? (:unsafe %))) args))
      (api/reg-finding!
       (assoc (meta node)
              :type :security/unsafe-yaml
              :message "CWE-502: :unsafe true disables SnakeYAML SafeConstructor.")))))

(def ^:private shell-invocations
  #{["sh" "-c"] ["bash" "-c"] ["zsh" "-c"] ["dash" "-c"]
    ["cmd" "/c"] ["cmd.exe" "/c"]})

(defn check-shell-interp
  "Flag shell interpreter invocations like (shell/sh \"bash\" \"-c\" ...)."
  [{:keys [node]}]
  (let [args  (map safe-sexpr (rest (:children node)))
        pairs (partition 2 1 args)]
    (when (some shell-invocations pairs)
      (api/reg-finding!
       (assoc (meta node)
              :type :security/shell-interp
              :message "CWE-78: Avoid shell interpreter (-c / /c). Pass an explicit arg vector.")))))
