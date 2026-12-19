# "Lock In" — App Requirements
**What this app must do. Nothing about how it's built lives in this file — see the full PRD for tech stack, architecture, and build tasks.**

---

## 1. Core Purpose

The app must exist to help Shadrach Adejare grow in consistency, focus, and personal development across mental, spiritual, physical, and professional life — for himself first, above any future user. It must run fully offline, store all data only on-device, and require no account, login, or server of any kind.

---

## 2. Profile & Personal Data

The app must:
- [ ] Store Shadrach's profile: name, date of birth, headline, bio, and skills (Graphic Design, Visual Identity, Clothing Design & Tech-Packs, Web Development, Mobile Development, AI-Augmented Workflows)
- [ ] Present an AI-inclusive, polished bio reflecting both his Creative Designer and Creative Developer work
- [ ] Let him edit any profile field at any time
- [ ] Provide a Personal Vault where he can import, store, and organize personal files of any type (documents, IDs, certificates, portfolio pieces, screenshots, etc.), with search and simple tagging/folders

---

## 3. Onboarding

The app must:
- [ ] Guide a first-time user through a welcome/vision explanation of what the app is for
- [ ] Walk through profile setup
- [ ] Explain each system permission (notifications, exact alarms, microphone, battery optimization) in plain language before the phone's own permission prompt appears
- [ ] Let him set up his daily schedule, pre-filled with his Mon–Fri routine as an editable default
- [ ] Introduce each of the four pillars (Mental, Spiritual, Physical, Work)
- [ ] Offer — never force — setup of the private recovery layer
- [ ] Explain, before he starts using the app, that data lives only on his device and how to back it up
- [ ] End with a clear "ready to lock in" confirmation

---

## 4. Daily Schedule

The app must track and reflect his actual routine:

**Morning (fixed, from ~7AM):** wake up → wash face/use bathroom → give thanks → speak into the day & pray → clean room → pushups (starting at 40, scaling toward 100) → hand grips (starting at 60, scaling toward 100) → drink water → meditate on the verse of the day → eat → clean house → rest/bathe.

**"Lock In" block (starts at a time he sets, default 1PM, shifts earlier if his day starts earlier):**
- Apply for jobs/internships — 2 hours
- Work / research / build — 4 hours
- Retire for the day — roughly 6 hours after Lock In

**Evening:** time with family/friends or TV → time with his partner (around 9/10–11PM) → prayer (11PM–11:30PM initially, scaling toward 12AM over time) → sleep until 7AM.

The app must:
- [ ] Let him set and adjust his wake time, Lock In time, and block durations
- [ ] Automatically know, at any given moment, what he's supposed to be doing right now based on this schedule
- [ ] Leave a dedicated Workout section in the app, but keep it empty for now — only the morning routine (pushups, grips) is tracked at this stage, since he hasn't started a separate workout program yet

---

## 5. Notifications, Reminders & Alarms

The app must:
- [ ] Send notifications, reminders, check-ins, motivational messages, and alarms roughly every hour during his active/waking hours
- [ ] Ask, on rotation, the exact check-ins he specified: *"How's your day going?" / "How're you feeling?" / "What are you up to?" / "What time did today start for you?" / "Are you in the mood to work out?" / "Have you done your body maintenance today?"*
- [ ] Suggest what he should be doing right now, based on the schedule in Section 4
- [ ] Remind him to drink water every 2 hours, with a daily cap of 3–4 bottles or 3–5 sachets, and let him log/confirm intake
- [ ] Remind him of his morning and evening prayer windows
- [ ] Alert him when the schedule moves from one block to the next
- [ ] Keep all of the above working even while the private recovery layer (Section 13) is active — the two systems run at the same time, not one-or-the-other
- [ ] Make every reminder, check-in, and alarm actually **vibrate noticeably** when it fires — not just show silently — with the most urgent alerts (wake alarm, Flee alarm) vibrating harder and longer than routine check-ins
- [ ] Never reveal sensitive details (especially anything related to the recovery layer) in a notification visible on the lock screen — previews stay generic; specifics only show once the phone is unlocked and the app is open
- [ ] Sync reminders and alarms to his phone's actual clock, and keep firing reliably even if the app is closed or the phone screen is off

---

## 6. Mental Focus

The app must:
- [ ] Provide a Pomodoro-style timer in 25-minute intervals for quiet, focused sitting time
- [ ] Offer alternatives to doom-scrolling when he needs a break: reading the Bible, watching a podcast, or learning something related to his field
- [ ] Periodically remind him not to lie to himself and to stay intentional

---

## 7. Spiritual Growth

The app must:
- [ ] Support a dedicated prayer and study time each morning, and each night from 11PM–11:30PM initially, gradually extending toward 12AM as he builds consistency
- [ ] Ask reflective questions on rotation: *"Have you spoken to God today?" / "Have you really connected with him today?" / a gentle reminder that He loves him and wants to be known more / "Do you feel closer or farther today?" / "Is anything preventing you from connecting with him today?"*
- [ ] Show a verse of the day
- [ ] Track a separate spiritual consistency streak

---

## 8. Physical Growth (Morning Routine)

The app must:
- [ ] Track daily pushups with a progressive target that scales from 40 toward 100, asking "How many did you do today?"
- [ ] Track daily hand grips with a progressive target that scales from 60 toward 100
- [ ] Show his progress over time
- [ ] Leave the broader Workout section blank/inactive for now, per Section 4

---

## 9. Work & Ideas

The app must:
- [ ] Ask daily: "What are you building or working on today?" and let him document it as text
- [ ] Let him record voice notes, saved clearly and reliably, either in the app or on his device
- [ ] Ask motivational check-ins: *"Are you a step closer or farther from your goal?" / "How's it going?"* — plus supportive motivational quotes
- [ ] Track his job/internship applications (company, role, date, status) alongside the 2-hour application block in his schedule

---

## 10. Water Tracking

The app must:
- [ ] Remind him to drink water every 2 hours
- [ ] Let him log each bottle or sachet consumed
- [ ] Track against a daily target of 3–4 bottles or 3–5 sachets
- [ ] Ask questions to confirm whether he's taken water that day

---

## 11. Consistency Tracking

The app must:
- [ ] Show a Day Counter — a running streak of consecutive "locked-in" days
- [ ] Show a rotating card with a motivational quote, a Bible verse, a reminder, or a reflective question
- [ ] Show a visual consistency/activity calendar so he can see his patterns at a glance
- [ ] Let him tap into a breakdown of his streak by individual pillar (Mental / Spiritual / Physical / Work), not just one blended number

---

## 12. Coaching & Smart Suggestions

The app must:
- [ ] Analyze his logged history — streaks, missed days, patterns — and generate actionable suggestions, not just raw data (e.g., noticing a missed routine and proposing a specific adjustment rather than just showing a broken streak)
- [ ] Detect a slipping pattern before it becomes a full drop-off and step in with a relevant nudge
- [ ] Choose which check-in or question to surface based on the time of day and his recent activity, not pure random rotation

---

## 13. Private Recovery Layer

The app must:
- [ ] Be accessible only by triple-tapping the Home icon in the app's own navigation bar
- [ ] Require a separate PIN to unlock, distinct from the rest of the app
- [ ] Stay visually hidden from anyone else using the phone — invisible unless deliberately triggered and unlocked
- [ ] Track his daily survival/consistency in overcoming his addiction, separately from the rest of the app's streaks
- [ ] Let him log triggers or urges when they happen
- [ ] Provide coping tools and researched methods to help him avoid slipping — mental, physical, and coping strategies
- [ ] Include relevant Bible verses to help clear his head in the moment, specifically for this purpose
- [ ] Provide a loud, unique "Flee" alarm button that, when pressed, sounds a distinct alert and pushes him to physically leave the situation, distract himself, and do whatever it takes not to slip — shout, run, drink cold water, or anything else needed
- [ ] Keep logging his daily progress in this section exactly as consistently as every other part of the app
- [ ] Continue sending check-ins, reminders, encouragement, and motivation notifications from the rest of the app even while this layer is active, without exposing what they relate to
- [ ] Treat a logged slip-up as something to learn from, not something to be shamed over — no punitive language or imagery when he logs an off day here

---

## 14. Data Backup & Restore

The app must:
- [ ] Let him export his entire data history into a single backup file at any time
- [ ] Guide him, step by step, on how and where to save that backup file — specifically when he's signing out of the app or about to delete it
- [ ] Let him share that backup file to storage of his choice (device, Google Drive, email, etc.)
- [ ] Guide a returning user, step by step, on how to load a backup file back into the app
- [ ] Have the app pick up exactly where he left off once a backup is restored, with everything working and updating in real time from that point on
- [ ] Never lose his data to a lost phone, accidental deletion, or app reinstall, as long as a backup exists

---

## 15. Settings

The app must let him control, at any time:
- [ ] His profile information and Personal Vault
- [ ] Which notification categories are on or off, and during what hours
- [ ] His schedule details — wake time, Lock In time, block durations, water targets, rep targets, prayer windows, and what counts toward a "locked-in day"
- [ ] His recovery layer PIN and accountability contact
- [ ] His backup and auto-backup preferences

---

## 16. What This App Is Not (Out of Scope)

The app must **not**:
- [ ] Require a login, account, or any server-based feature
- [ ] Sync data to the cloud or share data with anyone unless he explicitly exports and sends it himself
- [ ] Include social features, sharing, leaderboards, or any other user's data
- [ ] Include ads, monetization, or in-app purchases
- [ ] Build out a full workout module beyond the morning routine at this stage
- [ ] Shame, guilt, or punish him anywhere in the app — especially in the recovery layer — when he logs an honest setback

---

*This file defines scope only. For how any of this gets built — tech stack, libraries, permissions, architecture, and the build task list — see the full "Lock In" App PRD.*
