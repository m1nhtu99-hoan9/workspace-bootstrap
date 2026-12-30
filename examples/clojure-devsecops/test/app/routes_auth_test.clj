(ns app.routes-auth-test
  (:require [app.http :as http]
            [clojure.test :refer [deftest is testing]]
            [reitit.core :as r]))

(def ^:private http-methods
  #{:get :post :put :patch :delete :head :options})

;; Explicit allowlist of intentionally unauthenticated [path method] pairs.
;; Any new public endpoint must be added here (and reviewed in PR).
(def ^:private public-routes
  #{["/healthz"      :get]
    ["/readyz"       :get]
    ["/openapi.json" :get]
    ["/api/v1/login" :post]})

(def ^:private required-auth-middleware
  :app.auth/require-auth)

(defn- middleware-names [mw-coll]
  (->> mw-coll
       (keep (fn [mw]
               (cond
                 (map? mw)    (:name mw)
                 (vector? mw) (let [head (first mw)]
                                (when (map? head) (:name head)))
                 :else        nil)))
       set))

(defn- expand-route-endpoints
  "Return a seq of {:path :method :mw-names} for every HTTP endpoint in router."
  [router]
  (for [[path data] (r/routes router)
        :let [route-mw (:middleware data [])
              methods  (select-keys data http-methods)]
        [method mdata] (if (seq methods)
                         methods
                         ;; Catch bare {:handler ...} routes with no method map
                         (when (:handler data) {:any data}))]
    {:path     path
     :method   method
     :mw-names (middleware-names (concat route-mw (:middleware mdata [])))}))

(deftest all-non-public-routes-require-auth-middleware
  (let [router    (http/build-router)
        endpoints (expand-route-endpoints router)
        seen      (set (map (juxt :path :method) endpoints))]

    (is (seq endpoints) "Router compiled 0 routes (fail-closed).")

    (testing "Every non-public endpoint attaches required auth middleware"
      (doseq [{:keys [path method mw-names]} endpoints
              :when (not (contains? public-routes [path method]))]
        (is (contains? mw-names required-auth-middleware)
            (format "Route [%s %s] is missing %s middleware (found: %s)"
                    method path required-auth-middleware mw-names))))

    (testing "No stale entries remain in public-routes allowlist"
      (doseq [pub public-routes]
        (is (contains? seen pub)
            (format "Public allowlist entry %s does not match any compiled route." pub))))))
