# The director: memory, paths, and a link to a language model

A plan, written on 24 December 2026 from what you said that day. By the evening the director, two of its openings
and the link were built (section 9). The rest is yours to strike from and add to.

## 1. What you said, and how I read it

"Build deeper memory and options for the game. We need more paths that the family can take." And: "I'm wondering if
having some sort of small localized LLM model built into the game who's sole purpose is to give the game direction
would be good. Something that actually handles how the game progresses." Then, the same afternoon: "So could we have
the director in the game then give an experimental option to link to Ollama to have it talk to the language model of
our choice? I'm thinking a 4B model well-tuned would be a good supplementary piece."

I read three things in it.

- **Memory.** The game keeps a great deal and acts on little of it. What the family did should stay, and should
  change what comes next.
- **Paths.** Today every family is asked much the same things whatever it has done. A path is a line the family can
  go down that opens from its record and closes other lines.
- **Direction.** Something should decide what comes forward next, so the game has a shape and not only a calendar.
  That is the director. It runs by rules. A language model can advise it, as an experiment, through Ollama.

## 2. What the game has to stand on

- **Requests and answers.** About two dozen kinds of thing are put to the household, and strangers come to the door.
  Each comes by its own rule: a family short of food asks when it is short; the trail is proposed in June 1826, the
  ditch that October, the township in December.
- **What an answer leaves.** A family's regard, with the date and the reason for each change. A lease and its terms.
  An agreement. A line on the record.
- **The valley so far (step 54).** The record read back in seven kinds, and a count of every answer the household has
  given. The valley reads as deciding together, each to its own, or by the Hales' say.
- **A gap that page found.** Dealing hard costs the Hales little. Played to October 1827 with every request refused,
  one family left and the other thirteen stayed neutral. A family that thinks badly of the Hales goes; nobody stays
  and remembers.
- **What is thin.** The journal keeps its last 200 lines. Nothing a family decides in 1826 changes what it is asked
  in 1828. Thomas watches his father, and nothing comes of it yet.

## 3. Deeper memory

Three additions, all small, all kept with the save.

- **Marks.** Every choice on a path leaves a mark: the date, the choice, and a line in plain words. Later openings
  read the marks: one needs a mark, another is closed by it. The valley so far shows them as the road the family took.
- **A chronicle.** The few lines a year that should never fall off the end of the journal: a death, a family come or
  gone, a first, a flood, a mark.
- **What the families remember.** Their regard already keeps its reasons. The director reads them: the Pratts, lent
  hay in a hungry winter, speak for Abel; a family turned away twice takes its trouble elsewhere.

## 4. Openings: the family's paths

An opening is a path offered. It has a rule for when it can open, a question with a few answers, and what each answer
leaves: its effect in the simulation, its mark, and the openings it closes or makes possible. Nothing in an opening
happens unless the simulation has rules for it.

**Six to start,** each standing on something already built. Strike and add.

| Opening | When it opens | The ways it can go | What it leaves |
|---|---|---|---|
| **A hired hand** | A young man off the road, or a neighbor's son, when the household's work runs short | Hire him by the year for board and wages; settle him as a tenant on shares; send him on | More hands and a wage to meet; a tenant; or the work stays short |
| **The farm that's left** | A family leaves and sells (in the game today), or leaves and nobody buys | Work it; put a tenant on it; keep it for Thomas; give it to the valley as common | A second farm, rents, an inheritance, or common land |
| **Where Thomas learns** | Thomas turns thirteen, in June 1828 | The farm, as heir; Reed's counter; the smith or the surveyor; school in Haldane | His hours gone for a time, and what he comes back with; who carries the household on |
| **A share in Reed's store** | Reed is short of coin for his order from Haldane | Lend at interest; go partners for a share of the takings; refuse | Income tied to the road; and if Reed fails, the store |
| **A wagon bridge at the ford** | A spring when high water has stopped wagons on the road | The valley builds it in common; the Hales build it and take a toll; leave the ford | A free bridge; a toll, and what the families think of it; or wagons that wait |
| **A table for travellers** | Strangers at the door often enough, and hay already sold on the road | Martha keeps a public table for coin; hospitality stays free; leave it to Reed | Coin and a line of Martha's own; or the name of an open house |

**How the valley's reading changes them.** In a valley that decides together, the bridge and the empty farm come to
the families as questions for all. Under the Hales' say they come to Abel alone, and the families hear afterwards.
Where each sees to its own, somebody else may take the path first: Ezra Pratt builds the bridge.

**The hard road, as a path and not a penalty.** When the Hales have refused often enough, the families stop asking.
They take their needs to the Pratts, whose house becomes the one people go to. Proposals stop coming to the Hales, and
they hear of decisions once they are made. The Hales can live with that as proprietors (rents, tolls, tenants), or
mend it.

**Later, not in the first round:** sheep and wool, or butter and cheese to Haldane; potash and maple sugar; a saw at
the mill seat (with the sites of 1828); a meeting house; a marriage between two families; a son who goes West; a debt
in Haldane.

## 5. The director

The director decides which opening comes forward, and when. It is rules, in the simulation, so a game with no model
plays as it always has and the tests cover it.

- **Once a game week** it gathers the openings whose rules are met.
- **It weighs them** by need (work short, a family about to go, a child of an age), by how the valley reads, by what
  the families remember, and by what has not been seen lately.
- **It paces them.** One at a time. A few weeks between. A handful in a year. Nothing new in the dead of winter or
  just after a death, unless it is about that.
- **It keeps a log** in the save: what was open, what it chose, who chose (the rules, or a model by name), and why.
  The log is how you see its hand, and how I test it.
- **The valley meeting.** In a valley that decides together, I'd have its common matters come forward at a meeting in
  March, at the schoolroom, from 1828: the way a New England town did its business. The director writes the list of
  what is to be settled. Under the Hales' say there is no meeting.
- **What it leaves alone, for now.** The asks that come on dates of their own stay where they are. They can move
  under the director one at a time, later, so that the trail is proposed when the valley is ready for it and not on
  1 June.

## 6. The link to a language model (experimental)

Off unless you turn it on. With it off, nothing in the game changes.

- **How it connects.** Ollama runs on the same machine and answers on `http://localhost:11434`. The game sends it a
  request and reads the reply. No plugin, and no model inside the game. The settings hold the address and the model's
  name, picked from the list Ollama reports, with a button that tests the link.
- **What the model is sent.** Standing instructions; the valley so far, as text; the household in a few lines; the
  openings the rules allow, each with its reason; the director's last few choices.
- **What it may answer.** One of the openings offered, a sentence of why, and how the matter is put to the family, in
  a few sentences. Ollama holds the reply to that form, so the model can't choose a path the game doesn't have.
- **What it may not do.** Change a number, a rule or an option, or invent a person. Its words are shown as someone
  speaking; the options under them are always the game's own, so what is promised is what happens.
- **The save is the authority.** The model's choice is written into the save like a player's answer. A saved game
  replays from the save and never asks the model again.
- **When it is silent.** No reply in twenty seconds, or a reply that is not one of the openings: the rules choose, and
  the log says so. The game never waits on the model. An opening can come a few days later for it, no more.
- **The model.** Yours to choose. A 4B model (Gemma 3 4B is 3.3 GB on disk) should manage this: a choice among a few,
  and a paragraph. It is weak at sums and long records, which is why the rules keep the facts.
- **Tuning.** First a Modelfile: the standing instructions and a low temperature on whichever base model you pick,
  made with one Ollama command. The director's log is the material for training a model of our own later: what was
  open, what was chosen, what followed.
- **Telling whether it helps.** The log counts how often the model and the rules chose differently, how often the
  model gave no usable answer, and how long it took. You judge the rest by playing.

## 7. The steps

1. **The director, marks, the chronicle, and the first openings.** By rules. Old saves play on. The long unattended
   run answers openings like any request.
2. **The link.** The setting, the request to Ollama, the log, the test button. Built against a stand-in here, since I
   can't run Ollama where I work; the first real test is on your Mac.
3. **More openings,** a few at a time, as you add them. The country and its sites follow (the plan for 1828).

## 8. For you to decide

1. **The six openings:** which to strike, and what to add.
2. **The valley meeting** each March from 1828, as the place a valley that decides together settles its common
   matters: yes or no.
3. **The model's words:** may it write how a matter is put to the family, or only choose?
4. **The hard road:** should the families turn to the Pratts when the Hales keep refusing?


## 9. Where it stands (24 Dec, evening)

- **Built: the director** (step 55), as section 5 has it, except the valley meeting, which waits for your answer.
- **Built: two openings.** A hand for the season, without the tenant-on-shares answer. A table for travellers,
  without "leave it to Reed". The table was not first on my list. It came second because the hand never opens in
  your game: the Hales have food for 469 days and hours to spare, so nothing waits for hands. The table fits a
  household with a surplus and a road.
- **Built: marks and the chronicle** (section 3). What the families remember is not read by the director yet.
- **Built: the link** (step 56), as section 6 has it, except the Modelfile. Checked against a stand-in for Ollama,
  and not against any model.
- **Waiting for you:** the other four openings, and the four questions of section 8.
