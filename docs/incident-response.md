# GymTara incident response

- [ ] The first responder immediately alerts the gym owner and privacy lead
  privately. Record discovery time, earliest knowledge or reasonable belief,
  Manila and UTC timestamps, affected systems and the incident lead.
- [ ] Restrict access to evidence. Preserve relevant Supabase Auth, function,
  database, Vercel and deployment logs before expiry. Record source, time and
  handler. Keep tokens, passwords and raw exports out of tickets and chat.
- [ ] Contain the affected path. Revoke staff access or sessions, retire
  compromised entrance tags, pause affected operations or roll back code as
  appropriate. Rotate exposed secrets through their providers. Check access
  during any remaining token lifetime. Avoid overwriting evidence.
- [ ] Identify affected people, data types, time window, recipients, potential
  misuse and harm. Involve the controller and privacy/legal lead immediately.
  Assess unauthorized acquisition of sensitive or identity-fraud-enabling
  information and real risk of serious harm. Document the notification decision.
- [ ] For reportable breaches, track the 72-hour window from knowledge or
  reasonable belief and notify the National Privacy Commission and affected
  people as required. Describe the incident, data, mitigation, protective
  steps and contact route. Record delivery, delays and follow-up reports.
  Consult [NPC implementing rules, sections 38–42](https://privacy.gov.ph/implementing-rules-regulations-data-privacy-act-2012/).
- [ ] Test the fix on disposable accounts. Recheck staff revocation, member
  isolation, duplicate billing and attendance, validate any restore against
  deletion history, then reopen gradually and monitor.
- [ ] Record impact, recovery, timeline, corrective actions, responsible
  people and deadlines. Update the incident register and review reporting
  obligations even if individual notification was unnecessary.
