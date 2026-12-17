# Domain model

## Actors and boundaries

- **Viewing session:** The App conversation that hosts the canvas. Its identity comes from the
  canvas SDK context, not a plan root, selected run or iframe input.
- **Coordinated child:** An App session whose `coordinating_creator_session_id` is the viewing
  session, or reaches it through an intact chain of visible sessions. The coordinator relationship
  is distinct from original creation and repository membership.
- **Runtime subagent:** A task reported by the viewing conversation's runtime. It is not an App
  child session or an inferred step assignment.
- **Configured agent usage:** A name-level group from viewing-session billing. These credits are
  already included in the viewing-session total, not a per-invocation or child amount.
- **Plan/run owner:** Owns criteria, checklist marks, journal and acceptance. The canvas reads them
  through the existing confined paths. App session observations do not carry that authority.

## Terms and invariants

- **Activity** says whether a session is working or idle now. A session can be busy while waiting
  for input. A **busy period** is not lifetime active time, and idle is not completed work.
- **Attention** means a host-reported need for input, approval, trust or another status flag the
  App exposes. No prompt, choices, raw error payload or approval action is part of the view.
- **Empty** means a successful scoped observation has no visible children. **Unavailable** means
  the source or binding cannot support a claim. A last checked time is not evidence that a
  previously observed state stayed current.
