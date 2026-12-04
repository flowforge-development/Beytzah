// Install: cp reminder.ts ~/.config/opencode/plugins/beytzah-reminder.ts
// Loads automatically; injects the operating reminder into every session.

import { Plugin } from "@opencode/plugin"
import { appendFileSync, mkdirSync, readFileSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"

// Beytzah operating reminder.
// Injected into the system prompt at task start and every Nth model call,
// so the agent re-reads it mid-task instead of only at compaction.
const REMINDER =
  "Don't get distracted. Stop and think if what you are doing is really " +
  "fixing a bottleneck for the official task. Even if it is, when will you " +
  "stop? And is there a better way? What could you do that would solve every " +
  "problem in one swoop? Remember your prompt."

// One counter, two consumers: `shot` enforces OFAN_SHOT_CAP on write, this
// shows the spend on every injection so the number is never invisible.
function spent(): number {
  try {
    const p = join(homedir(), ".local/state/beytzah/shots.log")
    const lines = readFileSync(p, "utf8").split("\n").filter(Boolean)
    const sid = process.env.OPENCODE_SESSION_ID
    // Same scope shot enforces: this session. Cumulative ledger, session budget.
    return sid ? lines.filter((l) => l.includes(`\t${sid}\t`)).length : lines.length
  } catch { return 0 }
}

const EVERY = Math.max(1, Number(process.env.BEYTZAH_REMINDER_EVERY ?? 5) || 5)

export default Plugin.define({
  id: "beytzah.reminder",
  async setup(ctx) {
    const counts = new Map<string, number>()

    const registration = await ctx.session.hook("context", (event) => {
      const sessionID =
        (event as { sessionID?: string }).sessionID ??
        (event as { session?: { id?: string } }).session?.id ??
        "unknown"
      const n = (counts.get(sessionID) ?? 0) + 1
      counts.set(sessionID, n)

      if (n === 1 || n % EVERY === 0) {
        const n = spent()
        const cap = Number(process.env.OFAN_SHOT_CAP ?? 200) || 200
        event.system.push({
          type: "text",
          text: `[operating reminder] ${REMINDER}\n[captures this session: ${n}/${cap}]`,
        })
        try {
          const dir = join(homedir(), ".local/state/beytzah")
          mkdirSync(dir, { recursive: true })
          appendFileSync(join(dir, "reminder.log"), `${new Date().toISOString()} session=${sessionID} call=${n} captures=${spent()}\n`)
        } catch {}
      }
    })

    return () => void registration.dispose()
  },
})
