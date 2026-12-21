// The words of a reaction push, shared by the reaction-push function and its tests.

export interface ReactionPush {
  recipient_id: string
  reactor_id: string
  event_key: string
  reactor: string
  emoji: string
  about: string | null
}

/** One line like Messages' Tapbacks: who reacted, with what, and to what the member did. */
export function reactionPayload(push: ReactionPush): Record<string, unknown> {
  return {
    aps: {
      alert: { body: `@${push.reactor} reacted ${push.emoji} to ${push.about ?? 'your activity'}` },
      sound: 'default',
      'thread-id': 'reactions',
    },
    type: 'reaction',
    actor: push.reactor,
  }
}
