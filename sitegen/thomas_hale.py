"""The Many Lives of Thomas Hale: nine possible histories of the second generation (owner, 30 Nov 2026).
Writes design/thomas-hale.html (the opening and the index) and design/thomas-hale-1..9.html."""
import html, sys
sys.path.insert(0, '/home/claude/sitegen')
ROOT = '/home/claude/projectsettlement'
src = open('/home/claude/sitegen/design.py').read()
ns = {}
exec(src[:src.index('# ---------------------------------------------------------------- images')], ns)
page = ns['page']
L = lambda n: f'<a href="../log/step-{n:02d}.html">step {n}</a>'
TITLE = 'The Many Lives of Thomas Hale'
CREDIT = 'Written by Claude at the owner\'s request · 30 November 2026 · illustrative histories, not canon and not a plan'

# Each life: (short, title, years, plaque, body paragraphs, game box)
LIVES = [
 ('The prosperous Hale', 'Hale & Son', 'Thomas Hale, 1815–1889',
  'THOMAS HALE PARK · Given to the people of Haleton in 1891 by Clara Hale, in memory of her husband, merchant, miller and banker, who traded fairly with all who came up the valley road.',
  ['Abel Hale never gave anything away, and never cheated anyone either. When Ezra Pratt came up to the house short of food in the summer of 1825, Abel lent it against the Pratts\' harvest and wrote the loan in the ledger, and when the potatoes came in he collected, every pound. Thomas was ten and watched him do it. He also watched his father, the following spring, carry a sack of seed potatoes to the Pratts\' cabin and refuse payment, because, Abel said, a neighbor who can\'t plant can\'t pay you back next year either.',
   'It was Martha who kept the books. The ledger in the Haleton historical society is in her hand until 1838 and in Thomas\'s after it, and the habits are hers: every trade dated, every debt with its due day, a line drawn through it when it was paid. When the teamsters began stopping in 1826 to buy hay for their oxen, Abel wanted to charge what the market would bear. Martha told him to charge the going rate and be the place they stopped every time. Thomas, eleven, was sent out to fork the hay into their wagons and bring the coin to her, and at the end of every month he could tell you the total to the cent.',
   'He opened a store at the ford in 1838, with his father\'s money and his mother\'s ledger. A gristmill followed in 1842, on the creek below the footbridge; the first grain the valley grew for sale went through it. When the post office came in 1849 the postmaster was Thomas Hale, and the department named the office after him, which is how most towns of the time were named. He married Clara Whitcomb, Caleb\'s granddaughter, the same year.',
   'Ruth Hale wanted the store. She was the better arithmetician of the two, and everyone in the valley knew it, but the store went to the son, and Ruth married Eben Whitcomb and kept the Whitcomb dairy instead. She sold her butter through her brother\'s store at the price she set and not a cent less, and the two of them were cordial in public for fifty years.',
   'The hard test came in the panic of 1857. Thomas had opened a small bank in 1856, mostly farm notes. When the Haldane banks stopped paying out in coin, every note in the valley came due at once. He did not foreclose. He carried the farms through the winter on credit he could barely afford, and lost a third of what he had. When the railroad surveyors came in 1866 looking for a right of way, it was the farmers he had carried who sold them their land on his terms, and the depot went beside his mill.',
   'He died in 1889, the richest man in Haleton and not, by most accounts, a hated one. The meadow his father mowed for the teamsters\' hay became the park. Some of the old farm families still say the Hales got rich off everyone else\'s hard winters. Others say the Hales were the reason there was anyone left to have them.'],
  ['Hay sold at the going rate ({35}); food lent and repaid, not given or refused ({19}); fair rent on the old cabin ({29}).',
   'Thomas\'s card in the long test game of steps 33 to 35: "He\'s learning that a fair trade is how you get on" ({35}).',
   'Buying land from families who leave, at a fair price ({30}).']),
 ('The philanthropist', 'The Gift', 'Thomas Hale, 1815–1883',
  'THOMAS HALE PARK · Bequeathed to the town with the Hale Free Library and the land beneath it, by Thomas Hale, son of the founding household, "that every child of this valley may have what I was given."',
  ['The Hales gave. When the Pratts ran short in their first summer, Abel gave them food and wouldn\'t hear of repayment. When the Ashbys came too late in the year to build, Abel let them have the old cabin for nothing, and Martha brought them bread the first night. Thomas was eleven, and what he remembered all his life was Josiah Ashby\'s face at the door: a grown man trying not to weep in front of children.',
   'Martha had been a schoolteacher in Connecticut before she married. In the valley she taught Thomas and Ruth at the kitchen table in winter, and then the Pratt children, and then the Whitcombs\', until there were nine of them on the benches and Abel built a schoolroom onto the barn. Thomas grew up believing that a winter was for learning and that any child in the valley was partly his family\'s responsibility. It was not quite true, but he behaved as if it were.',
   'He was not a poor man. The hay sold well on the road, and the Hales had the first and best land. He started young: at fifteen he put the five dollars he had saved into the subscription for the 1830 bridge. He was an indifferent businessman and knew it, and he left the store and the mill to partners and spent his own money on the things the town did not yet pay for: the schoolhouse in 1836, a doctor\'s salary in the cholera summer of 1849, and the library, which he built in 1872 and stocked from his own shelves.',
   'Ruth taught in his schoolhouse for thirty-one years and never married. She had opinions about her brother\'s charity: that it came with his name on it, that the families who took it were expected to be grateful, that wages would have done more good than gifts. She said so at the dinner table and once, memorably, at the 1868 town meeting, where she argued for a school tax so that the school would not depend on anyone\'s generosity, including Thomas\'s. The tax passed. Thomas voted for it.',
   'There was a darker season. In the 1850s a mill owner from Haldane, Henry Cole, bought the water rights below the falls and set wages that the families who had come in on Thomas\'s goodwill could barely live on. Thomas fought him in the only way he knew, with charity: a free soup kitchen in the winter of 1857. Cole said, not unfairly, that Thomas Hale was paying his workers\' bills for him. The mill families remembered which of them had fed them.',
   'He died in 1883 with an estate a fraction of what his father had left him. The park and the library were the larger part of what was left.'],
  ['Requests answered "Give it" ({19}); the old cabin let freely ({29}); flour bought for families who are short, with the hay money ({35}).',
   'Thomas\'s tally weighted to "shared" ({20}); his card: "what you have is for sharing" ({35}).',
   'Schooling for children is not in the game yet; aspirations and education are on the design list.']),
 ('The commonwealth', 'The Hale\'s Creek Union', 'Thomas Hale, 1815–1888',
  'THOMAS HALE PARK · Once the Common of the Hale\'s Creek Union, 1847–1859, held by all and owned by none. Its fields still feed the city.',
  ['Abel Hale held that the valley\'s land should be worked in common. When the farmland question came, he argued for shared fields against Caleb Whitcomb, who wanted his own, and lost. Thomas was in his twenties by then and had read everything he could get on the subject: Robert Owen\'s New Harmony, which had failed in Indiana before Thomas was twelve; the Rochdale weavers\' cooperative store of 1844; the Fourierist phalanxes going up and coming down across the North. What struck him most was a thing from his own childhood. The valley had always kept its accounts in hours: the hours the Pratts owed for food, the hours each family put into the trail. Why not keep all of it that way?',
   'Abel died in the spring of 1846. In 1847 Thomas put the Hale land, his share and his mother\'s, into the Hale\'s Creek Union: common fields, a common dairy, common barracks for the hay, and a store where goods were priced by the hours of work in them and paid for in labor notes, the way a man named Josiah Warren had run a store in Cincinnati twenty years before. Eleven families joined. No member could sell land; it belonged to the Union and returned to it.',
   'Martha Hale lived in the Union for nine years and never quite believed in it. She kept her own hens and her own ledger, and when asked why, she said she had lived through 1816, the year without a summer, and had seen what a common granary was worth when everyone was hungry at once. Ruth believed in it completely for three years and then left, for reasons she never gave her brother. She married a Haldane printer, and her letters home are the best account of the Union that survives: sharp, affectionate, and certain it would fail.',
   'It lasted twelve years, longer than most. What broke it was the railroad. In 1859 the company wanted a right of way across the common fields, and the Union\'s rules said land could not be sold without every member\'s vote. Seven families voted to sell; four, led by Thomas, voted no. The seven left with what they could carry, sold their claims to the railroad by private deed, and the courts upheld them. The depot went where the Union\'s hay barracks had stood.',
   'Thomas lived thirty more years on what was left: four families, the dairy, and the fields nobody could sell. In the 1870s he corresponded with the American sections of the International Workingmen\'s Association and found them more interested in factories than in hay. He died in 1888 in a rented room above the dairy.',
   'The dairy is still a cooperative. The common fields became, after a long lawsuit in the 1920s, the Hale\'s Creek Land Trust, and they are the reason Haleton grew up the valley and not across it. The park is the old Common. The plaque does not mention the vote of 1859.'],
  ['The farmland decision going to shared fields (not in the game yet: the second zone is the owner\'s later pivot).',
   'Shared upkeep of the trail, each family\'s hours counted ({25}, {31}); work for food in the ledger ({19}, {34}).',
   'Hay not sold, or sold at the going rate and spent on others ({35}).']),
 ('The proprietor', 'Hale\'s Bridge', 'Thomas Hale, 1815–1894',
  'THOMAS HALE PARK · Grounds of the Hale estate, given to the City of Haleton in 1895. A second panel, added in 2009, lists the families who lost their farms to the Hale mortgages of 1857 and 1873.',
  ['Martha Hale never forgot 1816, the year without a summer, when the frost came in June and her family ate their seed corn by February. She raised her children on one rule: nobody is going to feed you. Abel agreed with her. When the Pratts asked for food the first summer, he said no; when they asked again, he said no again, and the Pratts left the valley in the spring and sold him their claim for what it would bring, which was almost nothing. When the Ashbys came, he let them the old cabin on the hard terms: a share of their harvest and a weekly rent in winter. Thomas was ten when the Pratts left and eleven when the Ashbys signed, and he learned two things in those years. That a family in trouble will sign anything. And that his father had never once gone hungry since they came.',
   'The bridge was his first enterprise. In 1830 the valley subscribed to replace the ford with a proper bridge, and the subscription fell short. Abel and Thomas made up the difference on condition that the bridge was theirs and the toll was theirs, and for forty years everything that crossed Hale\'s Creek paid a Hale. The hay to the teamsters went at the dear price; they paid it, because there was nowhere else to buy hay on that road.',
   'He bought debts. When a family borrowed from the Haldane banks, Thomas bought the note. When the panic of 1857 came, he called them in, and by 1859 he owned or held mortgages on more than half the farms in the valley. Most of the families stayed, as his tenants. He built a store and paid his hands in its scrip.',
   'Ruth Hale married Daniel Ashby, the son of the family her father had let the cabin to on hard terms, and in 1873, in the second panic, her brother foreclosed on their farm. She did not speak to him again. She moved to Haldane and raised her children there, and her grandson, a newspaper editor, wrote the first unflattering history of the valley in 1911. Thomas\'s own children read it.',
   'It would be easy to make him only a villain, and the city has tried both ways. He gave the land for the depot, the first high school and the courthouse square. He paid for the levee after the 1881 flood. He was the richest man in the county, and he made a town where there had been a valley, on his terms and to his profit.',
   'The park was the lawn of his house. In 2009, after a long public fight, the city added the second panel. People still argue about whether to rename it. So far the name has stayed, and so have both panels.'],
  ['Requests declined ({19}); the old cabin on hard terms ({29}); hay sold dear ({35}); the leaving family\'s claim bought ({30}).',
   'Thomas\'s card: "what you have is your own to keep" ({35}).',
   'A toll bridge, mortgages and scrip are not in the game yet. The 1830 bridge is (as a plan) ({31}).']),
 ('The road builder', 'The Grade', 'Thomas Hale, 1815–1891',
  'THOMAS HALE PARK · On the line of the first wagon road through the valley, 1826, laid out with the help of Thomas Hale, aged eleven, who went on to build the roads, the bridge and the railroad grade that made this city.',
  ['In the summer of 1826, the families cut a wagon trail up the valley behind the Hales\' claim, following the creek where the oxen could manage the grade, and Thomas, eleven, was given the job of carrying the stakes. Every evening he walked out to see how far they had come. When the families mended the ruts the next spring, he was the one who knew where the water ran off and where it pooled, and his father, a little surprised, let him decide.',
   'Abel was a builder by nature, not a talker. He did not much care what Thomas thought about property or trade, but he cared a great deal whether a thing was built properly, and he took the boy everywhere he worked. Martha wanted Thomas to stay on the farm. Ruth wanted to go with him and couldn\'t, and spent her life on the farm instead, running it, it turned out, better than either of the men.',
   'At seventeen Thomas went down the valley to work for a surveyor laying out the road over the pass to Carrow. He came back at twenty-four with a transit, a wife, and opinions about grades. He laid out the turnpike in 1841, the streets of the town when the post office came, and the stone bridge of 1853 that replaced the wooden one of 1830.',
   'His great fight was the railroad. In the 1860s the company\'s first survey ran the line over the pass, through Carrow, with a station seventeen miles from the valley. Thomas spent three years and most of his money proving that a line up Hale\'s Creek, following the grade the families had picked in 1826, was cheaper to build and cheaper to run. He won. Carrow, which had been the bigger town, never recovered.',
   'He died in 1891 after a fall from a trestle he was inspecting at seventy-six, which was not his job and which no one could stop him from doing. Ruth outlived him by ten years and left the Hale farm to the town as farmland, on the condition that it stay farmland. It still is, and is one of the green squares you see from the train.',
   'Haleton\'s Main Street, the railroad line and the path through the park still follow the line of the wagon trail of 1826, a hundred yards back from the creek. Almost nobody walking it knows that.'],
  ['The wagon trail cut together, families sharing the work ({25}); its traffic, wear and mending ({31}); the ford and the 1830 bridge ({31}).',
   'Records of each road\'s alignment and purpose kept from the first proposal: the Thinking Forward principle that later eras can trace.',
   'Children learning by doing ({20}); a road crew and a railroad are on the long list (Thinking Forward, Part IV).']),
 ('The keeper of the record', 'The Clerk', 'Thomas Hale, 1815–1897',
  'THOMAS HALE PARK · The old town common, laid out in 1834 under the first agreement of the valley and kept public, against every offer, by Thomas Hale, town clerk for fifty-one years.',
  ['The thing Thomas Hale remembered most clearly from his childhood was the day his father and Ezra Pratt stood at the creek and agreed that whoever came after them would leave a way down to the water. He was nine. Nothing was written down. His father said a man\'s word was enough. Thomas thought, even then, that it would be better to write it down.',
   'Abel kept no papers he could help. Martha kept all of them: the claim, the bounds walked and marked, every trade with the neighbors. Thomas grew up between the two of them, his father who governed by handshake and his mother who kept the receipts, and he became the second kind of man.',
   'When the valley held its first town meeting in 1834, Thomas, nineteen, was the only one who brought paper, and they made him clerk. He held the office for fifty-one years. He wrote down the first agreement as Abel and Ezra remembered it, and had both men sign it. He recorded every deed, every right of way, every lease, every public way to the creek. When the land office came he had already surveyed and recorded every claim in the valley, and his record was the one the courts accepted.',
   'He was not popular for it. Every time someone wanted to fence a way to the water, build across a right of way, or buy the common for a better use, Thomas produced the paper. The railroad wanted the common in 1867. The bank wanted it in 1888. A developer wanted it in 1895. He said no, by the record, every time, and the record held.',
   'Ruth married Samuel Pratt, and between them the Hales and Pratts held the valley\'s two oldest claims and its two oldest grudges and its one marriage that settled both. Her sons were the valley\'s lawyers. Thomas never married. He lived in the old cabin by the creek, the one the Hales built in 1824, and kept his records there.',
   'He died in 1897. The common is the park. His records, from the first agreement on, are the reason Haleton knows its own history.'],
  ['The first agreement and its public ways to the water ({18}); founding households recorded ({26}); claims marked and every right of way and lease kept ({30}).',
   'The game\'s own principle: records kept as things happen, never reconstructed later (Early game §19; Thinking Forward §55).',
   'Town meetings, a clerk and a land office come later.']),
 ('Ruth\'s town', 'The Cholera Year', 'Thomas Hale, 1815–1849 · Ruth Hale, 1818–1907',
  'THOMAS HALE PARK · Named in 1871 by his sister, Ruth Hale Dunning, postmistress of Haleton, for her brother Thomas, who died in the cholera of 1849 nursing his neighbors.',
  ['Abel had a son and a daughter, and he raised them as men of his time did: the son to inherit, the daughter to marry. He took Thomas everywhere, taught him to fell and build and bargain, and introduced him to the teamsters as the man who would run the place. Ruth he loved and overlooked. Martha did not overlook her. She taught Ruth the accounts, the ledger, the prices, the debts, and said nothing to Abel about it.',
   'Thomas was everything his father hoped: steady, generous, liked. He ran the store at the ford from 1840 and was the obvious man to lead the town when it became one. In the summer of 1849, cholera came up the valley road with an emigrant train bound west. Thomas was thirty-four. He nursed the sick in the old cabin because nobody else would, and he died in August, nine days after the first case.',
   'Abel was fifty-four and broken. He sat on the porch and let the store go. It was Ruth, thirty-one, widowed already, with two children, who opened it again in October, with her mother\'s ledger and her own name over the door. When the postal department wanted a postmaster in 1851, she applied, and got it, because the store was the post office and the store was hers. Women postmasters were not unknown, and the department cared about the mail more than the sex of the person sorting it.',
   'For the next fifty years, the town was Ruth\'s. She ran the store, the post office, and, without ever holding an office, the town meeting. She married again, a quiet surveyor named Dunning. She fought the railroad to a fair price for the farms and won it. When the town was incorporated in 1871 and the council wanted to name the common for her, she refused and named it for her brother.',
   'She said, all her life, that Thomas would have done it better. People who knew them both did not agree.',
   'She is in the plaque\'s last line, as the person who named it. The city has twice proposed adding her name to the park. Both times her great-grandchildren said she would not have wanted it.'],
  ['A child\'s life can end early: illness in the game is real (the flux, from the creek, is already modeled).',
   'Ruth is a full member of the household; what she sees is recorded like Thomas\'s ({20}). What she does with it in adulthood is not in the game yet.',
   'The Hales\' answers shape both children, not only the son.']),
 ('The one who left', 'Gone West', 'Thomas Hale, 1815–1903',
  'THOMAS HALE PARK · Named in 1908 by the schoolchildren of Haleton for the last surviving member of the founding household, who came up the valley in 1824, aged eight.',
  ['Thomas and his father quarreled for the first time when he was sixteen and never really stopped. The cause, as far as anyone could tell, was Lydia Pratt. The Hales and the Pratts had not been easy neighbors since the first winter, when Abel had refused the Pratts food and they had nearly died, and Abel would not have a Pratt in his house. Thomas married her anyway, in 1837, and they left for the West the following spring.',
   'Martha wrote to him every month for thirty years. Her letters, which he kept, are a better history of the valley than the one that was later published: the first school, the bridge, the cholera, the railroad, Abel\'s death in 1858, her own failing eyes. She never asked him to come home.',
   'He went to Ohio, then to Iowa, then, in 1849, with the rest of the country, to California. He did not get rich. Almost nobody did. Lydia died in Sacramento in 1852. He worked as a surveyor, a clerk, a deputy, and for a while ran a ferry on the American River.',
   'Ruth had stayed. She married Eben Whitcomb, kept the Hale farm, and became, in her own way, the person the valley asked. When her brother came back in 1871, at fifty-six, with a trunk and not much in it, she gave him the old cabin to live in. It was, she pointed out, where the family had started.',
   'He spent his last thirty years as the town\'s memory. In 1876, for the centennial, he wrote "A History of the Hale\'s Creek Settlement," in which he is generous to the Pratts and honest about his father. He talked to every schoolchild who asked about the old days, and plenty did.',
   'He died in 1903, the last of the founding household. The children petitioned the council to name the common after him, and they did. The plaque calls him a pioneer. He spent most of his life elsewhere, and he would probably have laughed at that.'],
  ['The Pratts turned away in their first year ({19}), and their regard of the Hales ({21}).',
   'A child who grows up to leave: aspirations and leaving home are on the design list (Early game §14, §17).',
   'Life histories kept from childhood, so the town\'s memory can be traced ({20}).']),
]

PRATTVILLE = ('Prattville', 'Ezra Pratt Park', 'Ezra Pratt, 1791–1872',
  'EZRA PRATT PARK · Site of the first camp of the Pratt family, April 1825. Ezra Pratt brought his family through a winter that nearly killed them, and stayed to found the town that bears his name.',
  ['In this history the Hales were hard and nobody made them otherwise. The Pratts came up the valley in April 1825 with a wagon, two pigs and the knowledge of how to smoke meat, and asked Abel Hale for food in July, and in August, and in December, and were refused each time. Abel had his reasons: his own stores were thin, and Martha remembered 1816. By February 1826 the Pratts were boiling the bones of a deer for the third time and Samuel, twelve, was setting snares in the snow in shoes made of sacking. Hannah Pratt was sick for six weeks. Nobody died. It was close.',
   'Ezra did not leave. He could not: there was nowhere to go in the snow, and by spring he had decided not to. He took the year\'s lessons. He dug a garden half again as big. He started his woodpile in August. He dug a root cellar, the first in the valley apart from the Hales\', and when the Whitcombs came that spring with cattle and nothing smoked, he traded them cured meat for a calf. When the teamsters began coming up the road in 1826, it was Ezra, not Abel, who met them: hay was the Hales\', but smoked venison and a bed on the floor were the Pratts\'.',
   'Every family who came after heard the story of the first winter, from the Pratts, in the Pratts\' cabin. Caleb Whitcomb, the Ashbys, the families after them, they all sided with the man who had been refused, and when the valley held its first meeting in 1834 they chose Ezra to run it. The inn he built at the ford in 1831 became the stage stop, the stage stop became the post office, and in 1838 the department named the office Prattville.',
   'Ezra was not a saint. He drove a hard bargain, held grudges, and never forgave the Hales. But he fed anyone who came to his door hungry, every time, for forty-seven years, and the town knew why.',
   'Thomas Hale lived. He farmed the Hale land, sold hay to the teamsters at whatever price his father set, married, raised four children, served one term on the school board, and died in 1890 at seventy-five. Abel and Martha are buried behind the old house. The Hales were never poor and never important. In the early settler stories, Thomas is the boy at the first homestead who once, in the winter of 1826, left a sack of potatoes on the Pratts\' doorstep at night without telling his father. That is nearly all anyone remembers of him.',
   'The creek is still Hale\'s Creek. Very little else is.'],
  ['Every request from the Pratts declined in their first year ({19}). A family that thinks badly enough of the Hales leaves ({21}); this one stays, and that is the turn.',
   'The family learning from its first winter: a bigger garden, an early woodpile, a root cellar ({34}).',
   'Reputation travels: newcomers already hear when a family left over the Hales ({30}). Leadership, inns and town meetings come later.'])


def links(text):
    for n in range(40, 0, -1):
        text = text.replace('{%d}' % n, L(n))
    return text


def life_page(i, life, total=9):
    short, title, years, plaque, paras, game = life
    prev = f'<a href="thomas-hale-{i - 1}.html">← {LIFE_SHORT[i - 2]}</a>' if i > 1 else '<a href="thomas-hale.html">← The opening</a>'
    nxt = f'<a href="thomas-hale-{i + 1}.html">{LIFE_SHORT[i]} →</a>' if i < total else '<a href="thomas-hale.html#what-it-shows">What it shows →</a>'
    pager = f'<nav class="pager" aria-label="Lives">{prev}{nxt}</nav>'
    head = 'Prattville: a history without Thomas' if i == 9 else f'Life {i} of 8: {html.escape(short)}'
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="thomas-hale.html">{TITLE}</a> / {head}</p>{pager}'
            f'<h2>{html.escape(title)}</h2><p class="dcredit">{html.escape(years)}</p>'
            f'<p class="dplaque">{html.escape(plaque)}</p>'
            f'<article class="dsection">' + ''.join(f'<p>{html.escape(p)}</p>' for p in paras) + '</article>'
            f'<aside class="dstands" aria-labelledby="game-h"><h3 id="game-h">How the game could get here</h3><ul>'
            + ''.join(f'<li>{links(g)}</li>' for g in game) + '</ul></aside>'
            f'{pager}</section>')
    open(f'{ROOT}/design/thomas-hale-{i}.html', 'w').write(page(f'Settlement — {TITLE}: {title}', f'{TITLE}. {head}: {title}.', body, foot=TITLE))


LIFE_SHORT = [l[0] for l in LIVES] + ['Prattville']

OPENING = [
 'Nadia Ferreira has forty minutes for lunch and spends them, most days in September, on the same bench in Thomas Hale Park.',
 'It\'s a long park, a few hundred yards of lawn between Main Street and the creek, with a path that runs its whole length a hundred yards back from the water, straighter than paths in parks usually are. Big sycamores. A bandstand nobody has used since the eighties. Down by the creek, a line of flat stones crosses the shallows, reset by the city in 1976 where the old ford was, and children walk across them on dares. At the north end there\'s an open shed on four tall posts with a roof that sits on pegs; the sign says it\'s a reconstruction of a hay barrack, built for the sesquicentennial, and people eat lunch under it when it rains.',
 'From the bench she can see the grain elevators by the rail yard, the glass of the new hospital wing, and past the levee, the fields. Haleton stops abruptly on the far side of the creek. Corn, then soybeans, then a dairy, then more corn, all the way to the ridge where the old road went over to Carrow. She has lived here eleven years and has never thought to ask why a city of sixty thousand has farms at the end of its streets.',
 'She works for the county water district. Her job, this month, is the creek: where it floods, where it used to flood, and which of the old easements down to the water are still public. That is how she came to read the plaque on the boulder by the path, which she had walked past for eleven years. It names Thomas Hale, son of the founding household, and gives a reason for the park.',
 'What it says depends on which Thomas Hale lived.',
]

INTRO = [
 'Thomas Hale is eight when the game begins, on 1 March 1824. His sister Ruth is five. They watch their father deal with every neighbor, visitor and stranger who comes to the door, and since step 20 the game has kept a tally of what they see: shared, traded, kept, refused, and since step 35, the hay money coming in. Nothing yet acts on it when they grow up. These nine histories are illustrations of what it could come to: what a player\'s choices in the 1820s might make of a man in the 1880s, and of a town in the present day.',
 'They are not canon and not a plan. They are written to be plausible: prices, panics, epidemics and institutions are those of the period, and nobody is a hero without cost. The places and families are the game\'s own: Hale\'s Creek, the ford, the valley trail, the Pratts, the Whitcombs, the Ashbys, Haldane down the valley and Carrow over the pass. The present-day city in eight of them is Haleton.',
]

INDEX = [
 (1, 'Fair trade, the store, the mill and the bank; carrying the farms through the panic of 1857.'),
 (2, 'His mother\'s schoolroom, his father\'s gifts, a library, and his sister\'s argument for a school tax.'),
 (3, 'The valley\'s hours turned into a cooperative commonwealth, until the railroad and a vote in 1859.'),
 (4, 'A toll bridge, bought debts and foreclosures; a park with a second panel.'),
 (5, 'The stake boy of 1826 who brought the railroad up the creek and ruined Carrow.'),
 (6, 'The first agreement written down, and a common kept public for fifty-one years.'),
 (7, 'Thomas dies in the cholera year; Ruth runs the town for fifty years and names the park for him.'),
 (8, 'A quarrel over Lydia Pratt, the West, and thirty years as the town\'s memory.'),
 (9, 'The Hales turn the Pratts away. Ezra Pratt survives the winter and founds the town.'),
]

CLOSING = [
 'The ninth history is the one to read last. Nothing in it is an accident. The Hales answered the Pratts\' requests the way a cautious family short of food might well answer them; the Pratts stayed through the winter, which in the game is never certain; Ezra learned from it, as families now do in their second year; and every family that came afterward heard how the first neighbors had been treated, as newcomers already can. The town that grew from that is Prattville, and Thomas Hale, born to the founding household with every advantage, is a footnote.',
 'That is the point of all nine. The game doesn\'t decide who Thomas Hale becomes, or whether the town is named for his family at all. The player does, through a thousand small answers in the 1820s, most of which don\'t feel important when they\'re made: a sack of food lent or refused, the terms on an empty cabin, the price of hay to a stranger, whether the trail is cut together. The game keeps the record of every one of them, from the first day, so that a park bench in the present can be traced back to a kitchen door in 1825.',
 'Nine histories are nine of many. The valley could grow into a market town or a railroad junction or a farming county that never becomes a city; it could fail entirely and go back to woods, with a few cellar holes and the name of a creek to show anyone was there. A town\'s history isn\'t written in advance. It accumulates, and the game\'s job is to keep it.',
]


def index_page():
    toc = ''.join(f'<li><a href="thomas-hale-{i}.html"><strong>{"Prattville" if i == 9 else f"{i}. " + html.escape(LIFE_SHORT[i - 1])}</strong></a>: {html.escape(t)}</li>' for i, t in INDEX)
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / {TITLE}</p>'
            f'<h2>{TITLE}</h2><p class="dcredit">{html.escape(CREDIT)}</p>'
            + ''.join(f'<p class="lead">{p}</p>' for p in INTRO[:1]) + ''.join(f'<p>{p}</p>' for p in INTRO[1:]) +
            '<article class="dsection"><h3>Thomas Hale Park, Haleton, an afternoon in September</h3>'
            + ''.join(f'<p>{html.escape(p)}</p>' for p in OPENING) + '</article>'
            f'<h3>The lives</h3><ol class="dlives">{toc}</ol>'
            f'<h3 id="what-it-shows">What the ninth life shows</h3>' + ''.join(f'<p>{html.escape(p)}</p>' for p in CLOSING) +
            '<nav class="pager" aria-label="Lives"><a href="../design.html">← Design docs</a><a href="thomas-hale-1.html">Life 1: The prosperous Hale →</a></nav></section>')
    open(f'{ROOT}/design/thomas-hale.html', 'w').write(page(f'Settlement — {TITLE}', f'{TITLE}: nine possible histories of the second generation, and of the town that grows from the valley.', body, foot=TITLE))


CSS = '\n/* The Many Lives of Thomas Hale */\n.dplaque{font:italic 17px/1.6 Georgia,serif;background:#ebe6d8;border:1px solid #cfc6ad;border-left:5px solid #8a7a52;border-radius:6px;padding:14px 18px;margin:8px 0 22px;color:#3d3a2f}\n.dlives{padding-left:22px}.dlives li{margin:10px 0;max-width:820px}\n'
st = open(f'{ROOT}/style.css').read()
if '.dplaque' not in st:
    open(f'{ROOT}/style.css', 'a').write(CSS)
index_page()
for i, life in enumerate(LIVES, 1):
    life_page(i, life)
life_page(9, PRATTVILLE)
print('thomas hale pages', len(LIVES) + 2)
