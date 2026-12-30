# Quality bar for engineering views

Open this file for an accessibility audit or a user-needs audit of an engineering view. Read one section only.

Contents:
- Scope and quoting rule
- The short version
- The eleven Government Design Principles
- Accessibility strategy facts for testing
- WCAG 2.2 AA checklist
- Verified versus inferred
- Sources

## Scope and quoting rule

This bar borrows public principles. It does not copy GOV.UK's look. The crown, the GOV.UK logotype, the GDS Transport typeface and the GOV.UK brand colours are reserved for government services. A site that is not part of GOV.UK must not use them (https://www.gov.uk/service-manual/design/making-your-service-look-like-govuk). Keep your own tokens, type and voice.

Text in quotation marks is copied word for word, and its URL sits next to it. Everything else is a paraphrase.

## The short version

1. Know who the view is for and what they must get done. Write it down. Check it with the real person.
2. Make it simple to use, not only simple to look at.
3. Shut nobody out. WCAG 2.2 level AA is the floor. Automated tools find only a minority of problems, so also test by hand.
4. Show evidence. Every claim that something works has a test, a measurement or a screenshot behind it. If it is unchecked, say so.
5. Ship small, look at what happens, then improve it. Delete what does not work.
6. Be consistent, not uniform. Use the same words and patterns for the same things, and improve them when you learn more.
7. Be open about how the view was made and what is still wrong.

## The eleven Government Design Principles

Source: https://www.gov.uk/guidance/government-design-principles (first published 3 April 2012, last updated 2 April 2025). The page lists eleven principles. The eleventh, on environmental impact, was added on 2 April 2025.

### 1. Start with user needs
Find out what users need by research and observation. Treat requests as clues, because "what they ask for isn't always what they need" (https://www.gov.uk/guidance/government-design-principles).
- In practice: write each need from the user's side (as a person in a situation, I need something, so that an outcome). Back it with something you observed.
- Check: each screen has a written need, and the need says whether it is observed or assumed.

### 2. Do less
Do only what only you can do. Reuse what works and link to other people's work. Focus on "the irreducible core" (https://www.gov.uk/guidance/government-design-principles).
- In practice: reuse existing components. Do not build a second way to do the same thing.
- Check: search the code for duplicate components or a second style system. List features that belong in another tool.

### 3. Design with data
Let evidence drive decisions, and keep measuring after release. Analytics "should be built-in, always on and easy to read" (https://www.gov.uk/guidance/government-design-principles).
- In practice: every ranking, score or estimate shows how it was computed. Measure whether a change helped.
- Check: each number on screen has visible basis text. Estimates are labelled as estimates.

### 4. Do the hard work to make it simple
Looking simple is easy. Being simple to use is hard. Do not accept "It's always been that way" (https://www.gov.uk/guidance/government-design-principles).
- In practice: plain words, one main thing per screen, and the system absorbs complexity. Keep technical detail one step away.
- Check: scan headings, tab names and button labels for unexplained jargon. Each error says what happened and what to do next.

### 5. Iterate, then iterate again
Start small, test with real users, keep what works and delete what does not.
- In practice: each version has a stated reason, a before and after, and a list of what was dropped.
- Check: a change log ties each edit to a need or a criterion. Before and after screenshots exist.

### 6. This is for everyone
Accessible design is good design. Favour legibility over elegance. Design for needs, not audiences.
- In practice: WCAG 2.2 AA is the floor. Test with tools and by hand. Cover tired, hurried or situationally limited users too.
- Check: run the WCAG checklist below, plus a keyboard-only and a screen reader pass.

### 7. Understand context
Design for people, not screens. Consider where, on what device and in what state they use it.
- In practice: find out the device, the interruptions and the time pressure. Support coming back after a break.
- Check: the view works at phone width. A returning user can see what happened while they were away.

### 8. Build digital services, not websites
A service helps people do something, and part of it happens outside the page.
- In practice: map the whole journey, including offline and terminal steps.
- Check: each screen names the next real-world step and where it happens.

### 9. Be consistent, not uniform
Use the same language and patterns. The page says this "isn't a straitjacket or a rule book" (https://www.gov.uk/guidance/government-design-principles), so improve patterns when you learn better ones.
- In practice: one token file, one name per action.
- Check: a button verb matches its confirmation message. Colours are defined in one place.

### 10. Make things open
Share code, designs, ideas and failures where you can.
- In practice: publish the rationale, the verification results and a list of known gaps. Keep private data private.
- Check: the docs mark each claim as verified or inferred and list known gaps.

### 11. Minimise environmental impact
Digital services use real energy, water and materials. Small improvements help.
- In practice: smaller pages, fewer requests, no idle work.
- Check: measure bundle size and font files. Look for polling and continuous animation.

## Accessibility strategy facts for testing

Source: https://design-system.service.gov.uk/accessibility/accessibility-strategy/

- Accessible by default is not claimed. The strategy does not use that phrase. It says "Using the GOV.UK Design System in a service does not immediately make that service accessible." (https://design-system.service.gov.uk/accessibility/accessibility-strategy/). Accessible components are a good start. Your own colours, copy, layout and flows can still break access. Test the finished view, not the parts.
- The floor is WCAG 2.2 level AA. The Service Manual sets "level AA of the Web Content Accessibility Guidelines (WCAG) 2.2 as a minimum" (https://www.gov.uk/service-manual/helping-people-to-use-your-service/making-your-service-accessible-an-introduction). AAA is a choice, not a requirement. If you adopt an AAA item, record that you did and why.
- Automated tools find a minority of problems. The strategy cites a 2017 GDS study where automated tools found about 30% of issues. A clean automated run is necessary but not enough.
- Test in three more ways: by keyboard alone, with zoom and reflow, and with a screen reader. Record each issue with who it affects and the exact browser, OS and assistive technology versions.
- The Service Manual lists minimum assistive technology combinations for a public beta: JAWS and NVDA with Chrome, Edge or Firefox; VoiceOver on iOS with Safari; TalkBack with Chrome; Windows Magnifier or Apple Zoom; Dragon with Chrome. It asks you to test up to at least 4x magnification (https://www.gov.uk/service-manual/technology/testing-with-assistive-technologies). If you cannot run these, say which you skipped.
- Deciding what to fix: a theoretical concern (no evidence of real impact) ranks below an evidenced one (research, usability results, user feedback, assistive technology behaviour, audits). A concern is high severity when there is reasonable evidence that it makes tasks hard or impossible for some people, it affects essential services, and service teams cannot fix it themselves.
- Universal design asks for tolerance for error and low cognitive effort. Progressive enhancement starts from semantic HTML.

## WCAG 2.2 AA checklist

Success criteria are from https://www.w3.org/TR/WCAG22/. Mark each line pass, fail, partial or not run. A line without evidence is not run, never pass.

| Item | Criterion | How to check |
|---|---|---|
| Text contrast 4.5:1 | 1.4.3 | Measure all text in light and dark themes, at desktop and phone width. |
| Non-text contrast 3:1 | 1.4.11 | Measure focus rings, input borders and icons against adjacent colours. |
| Keyboard | 2.1.1 | Complete the main flow with keys only. |
| Visible focus | 2.4.7 | A focus indicator shows at each step. |
| Focus not obscured | 2.4.11 | Focused elements are not hidden by sticky or overlay content. |
| Target size 24x24 CSS px | 2.5.8 | Measure every button, link and tab. |
| Reflow at 320 CSS px | 1.4.10 | No two-way scrolling; content stays usable. |
| Zoom 200% to 400% | 1.4.4 | No loss of content or function. |
| Text spacing | 1.4.12 | Apply the WCAG spacing override; nothing clips. |
| Reduced motion | 2.3.3 (AAA) | Honour the OS setting; animation and transition durations are near zero. |
| Status messages | 4.1.3 | Toasts and live updates use `aria-live` or `role="status"`. |
| Non-colour cues | 1.4.1 | Every status has an icon or word as well as colour. |
| Unusual words | 3.1.3 (AAA) | Domain terms are explained in place. |

## Verified versus inferred

Label every statement in an audit report.
- Verified: you ran a check or read the source and can point to the output or page.
- Inferred: you reasoned from code or docs but did not run it.
- Not tested: nobody checked it. Say so. Do not round it up to a pass.
- Proxies are rough. A readability score counts syllables and sentence length, not meaning. Only a session with a real user shows that copy is clear.
- Estimates are rules of thumb until measured against real use.

## Sources

Read 2026-10-15.
- Government Design Principles: https://www.gov.uk/guidance/government-design-principles
- GOV.UK Design System accessibility strategy: https://design-system.service.gov.uk/accessibility/accessibility-strategy/
- Making your service accessible, an introduction: https://www.gov.uk/service-manual/helping-people-to-use-your-service/making-your-service-accessible-an-introduction
- Testing with assistive technologies: https://www.gov.uk/service-manual/technology/testing-with-assistive-technologies
- Making your service look like GOV.UK (branding restrictions): https://www.gov.uk/service-manual/design/making-your-service-look-like-govuk
- WCAG 2.2: https://www.w3.org/TR/WCAG22/
