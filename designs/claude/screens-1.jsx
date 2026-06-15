/* easy_creds — screens */

// ═══════════════════════════════════════════════════════════════════
// 1) WELCOME / OUTSIDE-PROJECT PICKER
// ═══════════════════════════════════════════════════════════════════
function ScreenWelcome({ theme = "midnight" }) {
  const projects = [
    { name: "lighthouse-api",   kind: "rails",      path: "~/code/lighthouse-api",   when: "3m ago",  ok: true },
    { name: "atlas-web",        kind: "rails",      path: "~/code/atlas-web",        when: "2h ago",  ok: true },
    { name: "ferment-payments", kind: "rails",      path: "~/work/ferment",          when: "yesterday", ok: true },
    { name: "ops-tooling",      kind: "standalone", path: "~/dotfiles/ops",          when: "3d ago",  ok: true },
    { name: "old-monolith",     kind: "rails",      path: "~/legacy/monolith",       when: "2w ago",  missing: true },
  ];
  const [active, setActive] = React.useState(0);
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="welcome" label="welcome" status="○ idle">
      <TPrompt user="amber" host="macbook" cwd="~">$ easy_creds<Caret /></TPrompt>

      {/* Hero banner */}
      <div style={{
        marginTop: 6, marginBottom: 16,
        padding: "16px 18px",
        border: "1px solid var(--tui-border)",
        borderRadius: 10,
        background: "linear-gradient(135deg, color-mix(in srgb, var(--tui-accent) 8%, var(--tui-pane)), var(--tui-pane))",
        display: "flex", alignItems: "center", gap: 18,
      }}>
        <pre style={{
          margin: 0, fontSize: 11, lineHeight: "13px",
          color: "var(--tui-accent)",
          textShadow: "0 0 12px color-mix(in srgb, var(--tui-accent) 50%, transparent)",
        }}>{`╔═╗┌─┐┌─┐┬ ┬   ┌─┐┬─┐┌─┐┌┬┐┌─┐
║╣ ├─┤└─┐└┬┘───│  ├┬┘├┤  ││└─┐
╚═╝┴ ┴└─┘ ┴    └─┘┴└─└─┘─┴┘└─┘`}</pre>
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 15, color: "var(--tui-fg)" }}>
            Rails credentials, synced through 1Password.
          </div>
          <div style={{ fontSize: 12, color: "var(--tui-fg-dim)", marginTop: 4 }}>
            v2.4.0 · schema 2 · vault <span style={{ color: "var(--tui-accent)" }}>easy_creds</span> · signed in as <span style={{ color: "var(--tui-ok)" }}>amber@team.dev</span>
          </div>
        </div>
        <Pill kind="ok" glyph="●">connected</Pill>
      </div>

      <TDivider label="recent projects" />
      <TPane style={{ marginBottom: 14 }}>
        <div style={{ padding: "4px 0" }}>
          {projects.map((p, i) => (
            <MenuRow
              key={p.name}
              active={i === active}
              onClick={() => setActive(i)}
              glyph={p.kind === "rails" ? "◆" : "◇"}
              label={
                <span>
                  <span style={{ color: p.missing ? "var(--tui-err)" : "var(--tui-fg)" }}>{p.name}</span>
                  <span style={{ color: "var(--tui-fg-deep)", marginLeft: 10, fontSize: 12 }}>{p.path}</span>
                  {p.missing && <span style={{ color: "var(--tui-err)", marginLeft: 10, fontSize: 11 }}>(missing)</span>}
                </span>
              }
              right={
                <span style={{ display: "inline-flex", alignItems: "center", gap: 10 }}>
                  <Pill kind={p.kind === "rails" ? "info" : "dim"}>{p.kind}</Pill>
                  <span style={{ width: 70, textAlign: "right" }}>{p.when}</span>
                </span>
              }
            />
          ))}
        </div>
      </TPane>

      <TDivider label="actions" />
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10 }}>
        <ActionTile kbd="i" glyph="✚" title="init here" hint="register current dir & sync" />
        <ActionTile kbd="t" glyph="▦" title="templates" hint="manage template library" />
        <ActionTile kbd="s" glyph="⚙" title="settings" hint="vault, editor, provider" />
        <ActionTile kbd="q" glyph="⏻" title="quit" hint="exit cleanly" dim />
      </div>

      <HintStrip
        items={[
          { k: "↑↓", label: "move" },
          { k: "↵",  label: "open" },
          { k: "d",  label: "delete from registry" },
          { k: "/",  label: "filter" },
          { k: "?",  label: "help" },
        ]}
        right={<><Spinner label="watching 1Password session" /></>}
      />
    </Terminal>
  );
}
function ActionTile({ kbd, glyph, title, hint, dim }) {
  return (
    <div style={{
      border: "1px solid var(--tui-border)", borderRadius: 10,
      padding: "10px 14px",
      background: "var(--tui-pane)",
      display: "flex", alignItems: "center", gap: 12,
      opacity: dim ? .65 : 1,
    }}>
      <span style={{
        width: 32, height: 32, borderRadius: 8,
        background: "var(--tui-pane-2)",
        display: "inline-flex", alignItems: "center", justifyContent: "center",
        color: dim ? "var(--tui-fg-deep)" : "var(--tui-accent)",
        fontSize: 16,
      }}>{glyph}</span>
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 14 }}>{title}</div>
        <div style={{ fontSize: 11, color: "var(--tui-fg-deep)" }}>{hint}</div>
      </div>
      <Kbd accent>{kbd}</Kbd>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════════
// 2) SYNC ACTION MENU
// ═══════════════════════════════════════════════════════════════════
function ScreenSync({ theme = "midnight" }) {
  const actions = [
    { group: "Inspect", items: [
      { k: "s", g: "◉", label: "status",  hint: "compare local vs 1Password" },
      { k: "d", g: "✚", label: "doctor",  hint: "system health" },
    ]},
    { group: "Sync", items: [
      { k: "↑", g: "▲", label: "push",    hint: "local → 1Password", accent: true, active: true },
      { k: "↓", g: "▼", label: "pull",    hint: "1Password → local" },
      { k: "i", g: "✦", label: "init",    hint: "bootstrap from scratch" },
    ]},
    { group: "Edit", items: [
      { k: "e", g: "✎", label: "edit",    hint: "key-by-key interactive editor" },
      { k: "v", g: "▤", label: "editor",  hint: "open YAML in $EDITOR" },
      { k: "l", g: "⊞", label: "local",   hint: "local overlay submenu" },
    ]},
    { group: "Session", items: [
      { k: "w", g: "⎇", label: "switch env",  hint: "change environment" },
      { k: "q", g: "⏻", label: "quit",        hint: "exit cleanly", dim: true },
    ]},
  ];
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="sync" label="sync session">
      <TPrompt cwd="~/code/lighthouse-api" env="development">
        <span style={{ color: "var(--tui-fg)" }}>$ easy_creds sync</span>
      </TPrompt>

      {/* Status strip */}
      <div style={{
        display: "grid", gridTemplateColumns: "repeat(4, 1fr)", gap: 10,
        margin: "10px 0 16px",
      }}>
        <StatCard glyph="◆" label="project" value="lighthouse-api" sub="rails · git" />
        <StatCard glyph="⎇" label="env"     value="development"    sub="auto-detected" accent />
        <StatCard glyph="☁" label="1password" value="easy_creds"   sub="14 keys"  />
        <StatCard glyph="✓" label="local"   value="in sync"        sub="0 drift" ok />
      </div>

      <div style={{ display: "flex", gap: 16, height: "calc(100% - 200px)" }}>
        <TPane title="actions" right="› select" style={{ flex: 1.2 }}>
          <div style={{ padding: "10px 0" }}>
            {actions.map((grp, gi) => (
              <div key={gi}>
                <div style={{
                  padding: "8px 14px 4px", fontSize: 10, letterSpacing: ".22em",
                  textTransform: "uppercase", color: "var(--tui-fg-deep)",
                }}>── {grp.group} ──</div>
                {grp.items.map((it) => (
                  <MenuRow
                    key={it.label}
                    active={it.active}
                    glyph={it.g}
                    label={it.label}
                    hint={it.hint}
                    kbd={it.k}
                    dim={it.dim}
                  />
                ))}
              </div>
            ))}
          </div>
        </TPane>

        <TPane title="preview" right="push" accent style={{ flex: 1.4 }}>
          <div style={{ padding: 14, height: "100%", display: "flex", flexDirection: "column", gap: 10 }}>
            <div style={{ fontSize: 13, color: "var(--tui-fg-dim)" }}>
              About to compare <span style={{ color: "var(--tui-fg)" }}>config/credentials/development.yml.enc</span>
              <br />against 1Password item <span style={{ color: "var(--tui-accent)" }}>lighthouse-api · development</span>.
            </div>
            <div style={{
              border: "1px solid var(--tui-border)", borderRadius: 8,
              padding: 12, background: "var(--tui-pane-2)",
              fontSize: 13, display: "flex", flexDirection: "column", gap: 6,
            }}>
              <Row k="14 keys local" v="all readable" ok />
              <Row k="13 keys remote" v="1 missing on 1Password" warn />
              <Row k=".key file" v="will be synced as secure note" />
              <Row k="last push" v="3 days ago by amber" />
            </div>
            <div style={{ flex: 1 }}></div>
            <div style={{ fontSize: 12, color: "var(--tui-fg-deep)" }}>
              <span style={{ color: "var(--tui-warn)" }}>!</span> Push always offers a diff &amp; review step before any write.
            </div>
          </div>
        </TPane>
      </div>

      <HintStrip
        items={[
          { k: "↑↓", label: "move" },
          { k: "↵", label: "run" },
          { k: "w", label: "switch env" },
          { k: "?", label: "help" },
          { k: "q", label: "quit" },
        ]}
        right={<Pill kind="ok" glyph="✓">op authenticated</Pill>}
      />
    </Terminal>
  );
}
function StatCard({ glyph, label, value, sub, accent, ok }) {
  const c = accent ? "var(--tui-accent)" : ok ? "var(--tui-ok)" : "var(--tui-fg)";
  return (
    <div style={{
      border: `1px solid ${accent ? "var(--tui-accent)" : "var(--tui-border)"}`,
      borderRadius: 8,
      padding: "10px 12px",
      background: "var(--tui-pane)",
    }}>
      <div style={{ fontSize: 10, letterSpacing: ".18em", textTransform: "uppercase", color: "var(--tui-fg-deep)", display: "flex", alignItems: "center", gap: 6 }}>
        <span style={{ color: c }}>{glyph}</span> {label}
      </div>
      <div style={{ fontSize: 15, color: c, marginTop: 4 }}>{value}</div>
      <div style={{ fontSize: 11, color: "var(--tui-fg-deep)" }}>{sub}</div>
    </div>
  );
}
function Row({ k, v, ok, warn, err }) {
  const c = ok ? "var(--tui-ok)" : warn ? "var(--tui-warn)" : err ? "var(--tui-err)" : "var(--tui-fg-dim)";
  return (
    <div style={{ display: "flex", justifyContent: "space-between", gap: 12 }}>
      <span style={{ color: "var(--tui-fg-dim)" }}>{k}</span>
      <span style={{ color: c }}>{v}</span>
    </div>
  );
}

Object.assign(window, { ScreenWelcome, ScreenSync, ActionTile, StatCard, Row });
