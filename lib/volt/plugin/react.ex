defmodule Volt.Plugin.React do
  @moduledoc """
  Built-in React prebundle coordination for Volt dev mode.
  """

  @behaviour Volt.Plugin

  alias Volt.JS.PrebundleEntry.{Export, Import}

  @react_exports ~w(
    Children
    Component
    Fragment
    Profiler
    PureComponent
    StrictMode
    Suspense
    cloneElement
    createContext
    createElement
    createRef
    forwardRef
    isValidElement
    lazy
    memo
    startTransition
    use
    useActionState
    useCallback
    useContext
    useDebugValue
    useDeferredValue
    useEffect
    useId
    useImperativeHandle
    useInsertionEffect
    useLayoutEffect
    useMemo
    useOptimistic
    useReducer
    useRef
    useState
    useSyncExternalStore
    useTransition
    version
  )

  @impl true
  def name, do: "react"

  @impl true
  def prebundle_alias("react-dom/client"), do: "react"
  def prebundle_alias("react/jsx-runtime"), do: "react"
  def prebundle_alias("react/jsx-dev-runtime"), do: "react"

  def prebundle_alias(specifier) do
    if Enum.any?(merge_libs(), fn {spec, _names} -> spec == specifier end), do: "react"
  end

  @impl true
  def prebundle_entry("react") do
    {:proxy, "react.js",
     imports: [Import.default("React", from: "react")],
     exports:
       [
         Export.default("React"),
         Export.members(Enum.map(@react_exports, &{&1, "React.#{&1}"})),
         Export.named_from("react-dom/client", [
           "createRoot",
           "hydrateRoot",
           {"version", "reactDomVersion"}
         ]),
         Export.named_from("react/jsx-runtime", ["jsx", "jsxs"]),
         Export.named_from("react/jsx-dev-runtime", ["jsxDEV"])
       ] ++ merge_exports()}
  end

  def prebundle_entry(_specifier), do: nil

  # SHEETDELTA INTERIM PATCH (not the upstream shape — PR #24 generalizes this
  # via a `prebundle_externals` hook). React-ecosystem packages that import
  # `react`/`react-dom` must share the app's single React in dev; Volt's dev
  # prebundle otherwise gives each vendor its own inlined React ("Invalid hook
  # call"). We fold configured libs INTO the merged `/@vendor/react.js` proxy:
  # one OXC.bundle call → one React, and transitive react-dom deps (e.g.
  # `flushSync`) resolve within the same graph. The dev server's `rewrite_bare`
  # already applies `prebundle_alias/1`, so the app's import resolves to the same
  # vendor URL and the browser dedupes. Prod is unaffected — Volt.Builder.Resolver
  # never consults prebundle aliases. Configured via
  # `config :volt, react_prebundle_merge: [{specifier, names}]`.
  defp merge_libs, do: Application.get_env(:volt, :react_prebundle_merge, [])

  defp merge_exports do
    Enum.map(merge_libs(), fn {specifier, names} -> Export.named_from(specifier, names) end)
  end
end
