// The weekly digest's words and week, shared by the weekly-digest function and its tests.

export const DAY_MS = 24 * 60 * 60 * 1000
export const WEEK_DAYS = 7
// Friends named in the push before the rest are counted.
const NAMED_FRIENDS = 2

export interface DigestEntry {
  recipient_id: string
  friend_username: string
  episodes: number
  top_show: string
}

function episodes(count: number): string {
  return count === 1 ? '1 episode' : `${count} episodes`
}

/** The busiest two friends by name, then how many more watched, as one short alert. */
export function digestAlert(entries: DigestEntry[]): { title: string; body: string } {
  const named = entries.slice(0, NAMED_FRIENDS).map((entry) =>
    `@${entry.friend_username} watched ${episodes(entry.episodes)}, including ${entry.top_show}`
  )
  const rest = entries.length - named.length
  const more = rest === 0 ? '' : ` · ${rest === 1 ? '1 more friend' : `${rest} more friends`} watched too`
  return { title: 'Your Friends This Week', body: `${named.join(' · ')}${more}` }
}

/** The Sunday starting this week in UTC, so every retry in the same week counts as the same digest. */
export function weekStart(now: Date): string {
  return new Date(now.getTime() - now.getUTCDay() * DAY_MS).toISOString().slice(0, 10)
}

export function digestPayload(entries: DigestEntry[]): Record<string, unknown> {
  return {
    aps: { alert: digestAlert(entries), sound: 'default', 'thread-id': 'weekly-digest' },
    type: 'weekly_digest',
  }
}
