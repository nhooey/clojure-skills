---
tier: standard
min-era: 2024
---

# Worked Clojure and Babashka examples

_Concrete patterns illustrating the functional core, Malli boundaries, nil-punning guards, Babashka built-ins, and safe nREPL reloads._

## Core/shell boundary and errors as values

Keep pure decision logic free of I/O and return tagged maps from the core; handle I/O and exit codes in the shell:

```clojure
;; core.clj — pure, tested directly on plain maps
(defn parse-port [raw]
  (if-let [n (some-> raw parse-long)]
    (if (<= 1 n 65535)
      {:ok n}
      {:error {:reason :port/out-of-range :value n}})
    {:error {:reason :port/not-a-number :value raw}}))

;; shell.clj — reads env, prints diagnostics, sets exit status
(defn -main [& _]
  (let [{:keys [ok error]} (parse-port (System/getenv "APP_PORT"))]
    (if error
      (do (binding [*out* *err*] (prn error))
          (System/exit 1))
      (start-server! ok))))
```

## Malli boundary schema

Place `(m/=> ...)` directly beside boundary functions so `(malli.dev/start!)` instruments calls in the REPL and exports types to `clj-kondo`:

```clojure
(ns app.api
  (:require [malli.core :as m]))

(m/=> create-order [:=> [:cat [:map [:item-id :uuid] [:qty pos-int?]]]
                    [:or [:map [:ok :uuid]]
                         [:map [:error [:map [:reason :keyword]]]]]])
(defn create-order [{:keys [item-id qty]}]
  ...)
```

## Nil-punning guards

Use `contains?` and `some?` when `false` or `nil` is a valid map value, and `some->` for nullable chains:

```clojure
;; Safe when {:enabled false} is valid
(when (contains? cfg :enabled)
  (:enabled cfg))

;; Safe nullable pipeline
(some-> req :headers (get "x-user-id") str/trim not-empty)
```

## Babashka built-ins over shelling out

Use bundled libraries instead of invoking `find` or `jq`:

```clojure
(ns script
  (:require [babashka.fs :as fs]
            [cheshire.core :as json]))

(defn read-configs [dir]
  (->> (fs/glob dir "*.json")
       (mapv (comp #(json/parse-string % true) slurp fs/file))))
```

## Safe nREPL reload

Reload only changed namespaces through `clj-reload` or `tools.namespace` instead of `:reload-all`:

```clojure
;; Safe: reloads only modified namespaces
(user/reload)

;; Forbidden: reloads stateful dependencies and can hang the JVM
;; (require 'app.core :reload-all)
```
