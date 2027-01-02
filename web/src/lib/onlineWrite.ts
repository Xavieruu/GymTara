import { onlineManager } from '@tanstack/react-query'

// Local logout must clear the session even when the network is down.
export const localLogout = { networkMode: 'always', retry: false, gcTime: 0 } as const

// Run the connectivity check immediately. A paused confirmation could otherwise
// execute later, after the person at the desk or their session has changed.
export const onlineWrite = {
  networkMode: 'always',
  retry: false,
  gcTime: 0,
  onMutate() {
    if (!onlineManager.isOnline() || (typeof navigator !== 'undefined' && navigator.onLine === false)) {
      throw new Error('Reconnect and confirm the action again.')
    }
  },
} as const
