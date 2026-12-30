# Public sources behind w-thomas

Labels: **V** verified on a public page (publisher page, table of contents, author page, standard text);
**P** partly verified (title and author confirmed, the move is a reading of headings or descriptions);
**I** the writing move is an inference from the source. The skill describes moves; it never imitates a voice
or reuses sentences. Quotes stay short and carry their source.

## Anchors

| Source | Author | Feeds | Label |
|---|---|---|---|
| *The Software Architect Elevator* (O'Reilly 2020) and *37 Things One Architect Knows About IT Transformation*; architectelevator.com (Gregor's law, "The Architect's Path") | Gregor Hohpe | §5 register floor, §6.1 H1–H19; `hohpe-moves.md` | V (TOC and author pages) |
| RFC 9413, *Maintaining Robust Protocols* (IAB, June 2023), https://www.rfc-editor.org/rfc/rfc9413.html | Martin Thomson, David Schinazi | §3 Postel-style rule, §4 errors, §6.2 | V (full text) |
| *Software Design X-Rays* (Pragmatic 2018); *Your Code as a Crime Scene* (2nd ed. 2024) | Adam Tornhill | §6.3 code as data | V (publisher pages, chapter headings) |

## RFC 9413 terms used in the skill

| Term | Section | Label |
|---|---|---|
| Robustness principle, its three aspects (defects, attacks, the unexpected) | §2 | V |
| Flexible protocols: flexibility for user-provided input can be right | §2.3 | V |
| Applicability: guidance assumes implementations can be updated | §3 | V |
| Protocol decay; bug-for-bug compatible; de facto standard | §4.1 | V |
| "Tolerating unexpected input instead conceals problems" | §4.2 | V (quote) |
| Active maintenance; document a workaround with its desired end state and removal plan | §5 | V |
| Virtuous intolerance; error messages to the entity that made the error | §5.1 | V |
| "broad but not unanimous approval" | IAB note | V (quote) |
| Transfer of all of the above to prose | — | I |

## Style, audience and craft

| Source | Author | Feeds | Label |
|---|---|---|---|
| Rands in Repose, *Managing Humans* | Michael Lopp | §6.0 style, §6.5 coined names ("Stables and Volatiles"; "The Update, the Vent, and the Disaster") | V terms; I style |
| *The Manager's Path* (O'Reilly 2017) and her writing | Camille Fournier | §6.0 audience only | P |
| *The Staff Engineer's Path* (O'Reilly 2022); noidea.dog, "Being Glue" | Tanya Reilly | §6.5 composite story labelled; §6.6 business, user, team | V (TOC, talk page) |
| samnewman.io ("Don't Call It A Platform", 2023); *Building Microservices*, *Monolith to Microservices*, *Building Resilient Distributed Systems* | Sam Newman | §6.6 business grounding; §6.11 named patterns | V |
| huyenchip.com ("Agents", 2025; "Building LLM applications for production", 2023); *AI Engineering* | Chip Huyen | §6.4 define at first use, worked arithmetic, measurement with method | V |
| charity.wtf ("Deploys: It's Not Actually About Fridays", 2019) | Charity Majors | §6.7 owned stance, story as evidence, humour that argues | V |
| *Latency* (Manning 2025); penberg.org; Turso blog (group commit post) | Pekka Enberg; Turso engineers | §6.4 density, workload and percentile, where the gain stops | V (publisher page, posts) |
| CMU Database Group, 15-445/645 | Andy Pavlo et al. | §6.4 exact guarantee and its class | V page; I move |
| "Simple Made Easy" and other talks | Rich Hickey | §6.4 separate near-synonyms | P |
| Stripe blog ("Designing robust and predictable APIs with idempotency", 2017) | Brandur Leach | §6.8 shape; define at first use | V |
| Netflix TechBlog (TimeSeries tiered storage post) | Netflix engineers | §6.8 problem and cost first, numbers per stage, "why not stop here" | V |
| PlanetScale blog ("The principles of extreme fault tolerance", 2025) | Max Englander | §6.8 blast radius per failure mode | V |
| AWS Builders' Library | Amazon engineers | §6.8 problem, mechanism, numbers, trade-off | V |
| *Software Architecture: The Hard Parts* (O'Reilly 2021), ch. 15 "Prefer Bottom Line over Overwhelming Evidence" | Ford, Richards, Sadalage, Dehghani | §6.8 | V (TOC) |
| *Building Evolutionary Architectures* (2nd ed., O'Reilly 2022) | Ford, Parsons, Kua, Sadalage | §6.11 fitness function, named antipatterns | V (TOC) |
| "The Lisp Curse", http://www.winestockwebdesign.com/Essays/Lisp_Curse.html | Rudolf Winestock | §6.8 one thesis early; social explanation of a technical effect | V |
| *Grokking Simplicity* (Manning 2021); The Eric Normand Podcast | Eric Normand | §6.7 actions, calculations, data; one plain question per piece | V; I tone |
| Theo Browne (t3.gg) videos; ThePrimeagen, *The Standup* episodes (third-party transcripts) | Theo Browne; ThePrimeagen | §3, §5, §6.12 planning moves L1, L3, L6, L7, read-pause-react loop | P (transcripts reproduced by third parties) |
| "Clean" Code, Horrible Performance (2023); Performance Excuses Debunked (2023), computerenhance.com | Casey Muratori | §6.12 moves L1, L2, L4, L5, L7 | V for "Clean" Code (opening question and five rules checked); P for Performance Excuses (read by one researcher, not rechecked) |
| Ghostty Devlog 006 (2024), mitchellh.com; We Rewrote the Ghostty GTK Application (2025) | Mitchell Hashimoto | §6.12 moves L4, L5, L6 | V for Devlog 006 (7.3x microbenchmark and about 2x wall time checked); P for the GTK post |
| *Writing for Developers: Blogs That Get Read* (Manning 2025); ch. 8 excerpt published by the authors | Piotr Sarna, Cynthia Dunlop | §6.12 post patterns; AS37 | V (table of contents, publisher page; Bug Hunt excerpt); P (other chapter bodies not read) |
| *Living Documentation: Continuous Knowledge Sharing by Design* (Addison-Wesley 2019) | Cyrille Martraire | §6.12 knowledge moves L-D1 to L-D7 | P (chapter and section titles from the publisher; book body not read) |
| martinfowler.com bliki ("Sensible Default", "Paracelsus Maxim", "Strangler Fig", "Branch By Abstraction", "Architecture Decision Record") | Martin Fowler | §6.11 entry shape, dose, renaming a misleading metaphor | V |
| *Infrastructure as Code* (3rd ed., O'Reilly 2025) | Kief Morris | §6.11 expand and contract, configuration drift, snowflake systems | V (contents) |
| *Laws of UX*, lawsofux.com | Jon Yablonski | §6.10 Postel, Jakob, Hick, Choice Overload, Miller, Chunking, Tesler, Doherty | V |
| *Code That Fits in Your Head* (2021); blog.ploeh.dk | Mark Seemann | §4 hierarchy of communication; §6.9 seven as a symbol | V |
| Miller (1956), "The Magical Number Seven, Plus or Minus Two"; Cowan (2001), "The magical number 4" | George A. Miller; Nelson Cowan | §6.9 | V (bibliographic, abstract) |
| GOV.UK design principles; ASD-STE100; Minto Pyramid Principle | GDS; ASD; Barbara Minto | §3, §6.9 plain language, answer first | P |
| "Blameless PostMortems and a Just Culture" (Etsy, 2012) | John Allspaw | H3 pairing: the system condition, not a person, as the subject | P |

## Do not quote

These wordings are not verified as written. Do not attribute them:
- "architects fold space" (the verified wording is the section title "Folding a Complex Space into One Dimension");
- "operating at scope" (Reilly's verified headings are "What's Your Scope?" and "What Shape Is Your Role?");
- "What question can't you answer?" as a Majors quote.
- Hashimoto "attributes the gap to Amdahl's law": the devlog links the phrase "other bottlenecks" to Amdahl's law
  and does not name it in the text.
- Any definition from *Living Documentation* beyond its section titles: the book body was not read.
