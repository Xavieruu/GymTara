import assert from 'node:assert/strict'
import test from 'node:test'
import { loginError, passwordProblem, passwordError } from '../src/features/auth/login.ts'

test('email quota offers a password without promising a cooldown', () => {
  const message = loginError({ status: 429, code: 'over_email_send_rate_limit' }, 'email')
  assert.match(message, /password/)
  assert.doesNotMatch(message, /minute/)
  assert.match(loginError({ status: 429 }, 'password'), /Too many attempts/)
})

test('authentication failures are distinct and never echo provider messages', () => {
  assert.match(loginError({ code: 'invalid_credentials' }, 'password'), /Incorrect email or password/)
  assert.match(loginError({ code: 'email_not_confirmed' }, 'password'), /Confirm your email/)
  assert.match(loginError({ code: 'otp_expired' }, 'code'), /expired/)
  assert.match(loginError({ name: 'AuthRetryableFetchError' }, 'email'), /connection/)
  assert.doesNotMatch(loginError({ message: 'private details' }, 'password'), /private details/)
})

test('new passwords must match exactly and provider failures keep account details private', () => {
  assert.match(passwordProblem('short', 'short'), /8 characters/)
  assert.match(passwordProblem('        ', '        '), /8 characters/)
  assert.match(passwordProblem('eight888 ', 'eight888'), /don’t match/)
  assert.equal(passwordProblem('eight888 ', 'eight888 '), '')
  assert.match(passwordError({ code: 'reauthentication_needed' }), /sign back in/)
  assert.match(passwordError({ status: 429 }), /Too many/)
  assert.doesNotMatch(passwordError({ message: 'private details' }), /private details/)
})
