# Paperclip codebase graph (static map)

Generated from workspace manifests and repository layout at commit `b26c0edf23` (2026-11-18 snapshot in this checkout).

## 1) High-level architecture

```mermaid
flowchart TB
  subgraph Clients
    UI["@paperclipai/ui\nReact/Vite board UI"]
    CLI["paperclipai (cli)\nCLI, service mgmt, agent commands"]
  end

  subgraph ControlPlane["Control plane"]
    SERVER["@paperclipai/server\nExpress API, orchestration, auth, realtime, routes/services"]
  end

  subgraph DataContracts["Data & contracts"]
    DB["@paperclipai/db\nDrizzle schema/migrations/clients"]
    SHARED["@paperclipai/shared\nTypes, constants, validators, API paths"]
  end

  subgraph Execution["Agent execution & adapters"]
    ADAPTERS["Adapter packages\nclaude/codex/cursor/gemini/grok/kimi/\nopenclaw/opencode/pi/hermes(+gateway)"]
    ADAPTER_UTILS["@paperclipai/adapter-utils"]
    RUNNER["@paperclipai/paperclip-runner\nRunner/runtime package + protocol"]
    EVAL["@paperclipai/paperclip-eval-kernel"]
  end

  subgraph Extensibility["Extensibility"]
    PLUGIN_SDK["@paperclipai/plugin-sdk"]
    PLUGINS["Plugins\nexamples, sandbox providers, first-party plugins"]
    SKILLS["@paperclipai/skills-catalog\n+ repo skills/"]
    TEAMS["@paperclipai/teams-catalog"]
  end

  subgraph Ops["Ops & assets"]
    SCRIPTS["scripts/\ndev, release, CI helpers, install, verification"]
    DOCKER["Dockerfiles / docker/\nimages, runtime, smoke fixtures"]
    DOCS["doc/, docs/, rules/, tests/\nspecs, plans, e2e/smoke/unit suites"]
  end

  UI -->|HTTP/WS API| SERVER
  CLI -->|API / local ops| SERVER
  SERVER --> DB
  SERVER --> SHARED
  UI --> SHARED
  CLI --> SHARED
  DB --> SHARED

  SERVER --> ADAPTERS
  SERVER --> ADAPTER_UTILS
  SERVER --> RUNNER
  SERVER --> PLUGIN_SDK
  SERVER --> SKILLS
  CLI --> ADAPTERS
  UI --> ADAPTERS
  ADAPTERS --> ADAPTER_UTILS
  ADAPTERS --> SHARED
  ADAPTER_UTILS --> SHARED
  RUNNER --> EVAL
  PLUGINS --> PLUGIN_SDK
  PLUGIN_SDK --> SHARED
  SKILLS --> SHARED

  SCRIPTS -.build/dev/test/release.-> SERVER
  SCRIPTS -.-> UI
  SCRIPTS -.-> CLI
  DOCKER -.package/runtime.-> SERVER
  DOCKER -.-> RUNNER
```

## 2) Workspace package dependency graph (internal)

```mermaid
flowchart LR
  subgraph RootCLI["Root / CLI"]
    root["paperclip (repo root)"]
    cli["paperclipai\ncli"]
  end

  subgraph Plane["Server / UI / Core"]
    server["@paperclipai/server\nserver"]
    ui["@paperclipai/ui\nui"]
    db["@paperclipai/db\npackages/db"]
    shared["@paperclipai/shared\npackages/shared"]
  end

  subgraph Adapters["Adapters & adapter utils"]
    au["@paperclipai/adapter-utils"]
    a_claude["@paperclipai/adapter-claude-local"]
    a_codex["@paperclipai/adapter-codex-local"]
    a_cursor_c["@paperclipai/adapter-cursor-cloud"]
    a_cursor_l["@paperclipai/adapter-cursor-local"]
    a_gemini["@paperclipai/adapter-gemini-local"]
    a_grok["@paperclipai/adapter-grok-local"]
    a_kimi["@paperclipai/adapter-kimi-local"]
    a_openclaw["@paperclipai/adapter-openclaw-gateway"]
    a_opencode["@paperclipai/adapter-opencode-local"]
    a_pi["@paperclipai/adapter-pi-local"]
    a_hermes["@paperclipai/hermes-paperclip-adapter"]
    a_hermes_gw["@paperclipai/adapter-hermes-gateway"]
  end

  subgraph RunnerEval["Runner / eval"]
    runner["@paperclipai/paperclip-runner"]
    evalk["@paperclipai/paperclip-eval-kernel"]
  end

  subgraph PluginsSDK["Plugins / SDK / catalogs"]
    psdk["@paperclipai/plugin-sdk"]
    skills_cat["@paperclipai/skills-catalog"]
    teams_cat["@paperclipai/teams-catalog"]
    p_create["@paperclipai/create-paperclip-plugin"]
    p_ex1["@paperclipai/plugin-authoring-smoke-example"]
    p_ex2["@paperclipai/plugin-file-browser-example"]
    p_ex3["@paperclipai/plugin-hello-world-example"]
    p_ex4["@paperclipai/plugin-kitchen-sink-example"]
    p_ex5["@paperclipai/plugin-orchestration-smoke-example"]
    p_fake["@paperclipai/plugin-fake-sandbox"]
    p_wiki["@paperclipai/plugin-llm-wiki"]
    p_diff["@paperclipai/plugin-workspace-diff"]
  end

  subgraph OtherPkgs["Other workspace packages (no internal deps shown)"]
    mcp["@paperclipai/mcp-server"]
    gsheets["@paperclipai/google-sheets-mcp-server"]
    kv["@paperclipai/kv-demo-mcp-server"]
    tailscale["@paperclipai/tailscale-https-broker"]
    sandbox_plugins["sandbox-provider plugins\n(boxd/cloudflare/createos/daytona/e2b/exe-dev/kubernetes/modal/novita)"]
    runtime_dists["paperclip-*-runtime-distribution"]
    tools_pkg["@paperclipai/typecheck-sandbox-providers"]
    speko["@paperclipai/speko-voice-proof"]
  end

  %% CLI deps
  cli --> a_claude & a_codex & a_cursor_c & a_cursor_l & a_gemini & a_grok & a_kimi & a_opencode & a_pi & a_openclaw & au & db & server & shared & a_hermes

  %% Core deps
  server --> a_claude & a_codex & a_cursor_c & a_cursor_l & a_gemini & a_grok & a_kimi & a_openclaw & a_opencode & a_pi & au & db & a_hermes & psdk & shared & skills_cat & runner
  ui --> a_claude & a_codex & a_cursor_c & a_cursor_l & a_gemini & a_grok & a_kimi & a_openclaw & a_opencode & a_pi & au & a_hermes & shared & psdk
  db --> shared
  au --> shared
  psdk --> shared
  skills_cat --> shared
  mcp --> shared

  %% Adapter deps
  a_claude --> au & shared
  a_codex --> au & shared
  a_cursor_c --> au
  a_cursor_l --> au
  a_gemini --> au
  a_grok --> au & shared
  a_kimi --> au
  a_openclaw --> au
  a_opencode --> au
  a_pi --> au
  a_hermes --> au
  a_hermes_gw --> a_hermes

  %% Runner / plugins
  runner --> evalk
  p_create & p_ex1 & p_ex2 & p_ex3 & p_fake & p_wiki & p_diff --> psdk
  p_ex4 & p_ex5 --> psdk & shared
```

## 3) Notes

- **50 workspace packages / 78 internal dependency edges** discovered from `package.json` manifests (excluding `node_modules`).
- Some plugin/provider packages are intentionally excluded from the pnpm workspace for standalone install/release flows; they still live in-repo under `packages/plugins/...`.
- This is a structural map, not a runtime call graph. For runtime behavior, trace from `server/src/index.ts`, route/service modules, adapter implementations, and UI entry/routes.
