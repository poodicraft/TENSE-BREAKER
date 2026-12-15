"""Builds data/chats.json - the TimeTalk group chats Tempo has at home.

One chat per world. Friends post messages; at every "choice" the player
picks a reply. Exactly one reply follows the world's tense rules, the other
two contain a typical mistake. A wrong pick shows the explanation (from
GrammarBot) and the player tries again.

Step forms:
  ('mia', 'text')                       a friend's message
  ('system', 'text')                    a grey system line (someone joined / left)
  ('choice', situation, answer, [wrong, wrong], explanation[, tense])
"""
import json
import os

ROOT = os.path.join(os.path.dirname(__file__), '..')

FRIENDS = {
    'mia': {'name': 'Mia', 'color': '#ff6fd8', 'status': 'doing homework'},
    'leo': {'name': 'Leo', 'color': '#5effa0', 'status': 'playing Space Farmers 3'},
    'zoe': {'name': 'Zoe', 'color': '#ffb347', 'status': 'drawing'},
    'max': {'name': 'Max', 'color': '#7fb8ff', 'status': 'eating snacks'},
}

CHATS = {}

# ------------------------------------------------------------------ WORLD 1
CHATS['1'] = {
    'tense': 'present_simple', 'channel': 'general', 'time': '4:05 PM',
    'topic': 'Weekends, hobbies and routines',
    'rule': 'Reply in the Present Simple: habits, routines and facts.',
    'steps': [
        ('system', 'Tempo is online.'),
        ('leo', 'Yo Tempo! Finally online!'),
        ('mia', "Hi! We're talking about our Saturday routines."),
        ('zoe', 'I always sleep until ten on Saturdays haha'),
        ('max', 'Same. My mum says I sleep like a cat.'),
        ('choice', 'Tell them what you usually do on Saturday mornings.',
         'I usually play football with my cousin.',
         ['I usually plays football with my cousin.', 'I usually playing football with my cousin.'],
         'With I we use the base verb: I play (no -s, no -ing).'),
        ('leo', 'Nice! Which team do you support?'),
        ('choice', "Answer Leo's question. Your team wins a lot!",
         'I support the Blue Lions. They win almost every match!',
         ['I supports the Blue Lions. They wins almost every match!',
          'I am support the Blue Lions. They are win almost every match!'],
         'I support, they win: no -s with I and they, and no am / are before the verb.'),
        ('max', 'Lol my team never wins.'),
        ('zoe', "Max, your team doesn't even have a name xD"),
        ('choice', 'Ask Zoe a Yes / No question: does she draw every day?',
         'Zoe, do you draw every day?',
         ['Zoe, does you draw every day?', 'Zoe, are you draw every day?'],
         'Questions with you start with Do: Do you draw...?'),
        ('zoe', 'Yes, I do! I draw before school every morning.'),
        ('zoe', 'I post everything in #art-corner.'),
        ('choice', "Tell them about your sister's hobby: no drawing, but singing.",
         "My sister doesn't draw, but she sings in a choir.",
         ["My sister don't draw, but she sing in a choir.",
          "My sister doesn't draws, but she sings in a choir."],
         "She -> doesn't + base verb (doesn't draw), and she sings with -s."),
        ('mia', 'Cool! What time does the choir start?'),
        ('choice', "Answer Mia's Wh- question.",
         'It starts at six o\'clock on Fridays.',
         ['It start at six o\'clock on Fridays.', 'It is start at six o\'clock on Fridays.'],
         'It -> verb + s: it starts. Timetables use the Present Simple.'),
        ('mia', 'Maybe I can come and listen one day!'),
        ('leo', 'Guys, I have to go. My dad needs help in the garden.'),
        ('choice', 'Ask Leo a Wh- question: how often does he help his dad?',
         'How often do you help your dad?',
         ['How often you help your dad?', 'How often does you help your dad?'],
         'Wh- word + do + you + base verb: How often do you help...?'),
        ('leo', 'Every Saturday haha. See you!'),
        ('system', 'Leo went offline.'),
        ('mia', 'Bye everyone! Same time next week?'),
    ],
}

# ------------------------------------------------------------------ WORLD 2
CHATS['2'] = {
    'tense': 'present_progressive', 'channel': 'gaming', 'time': '7:40 PM',
    'topic': 'What is everyone doing right now?',
    'rule': 'Reply in the Present Progressive: am / is / are + verb-ing.',
    'steps': [
        ('system', 'Tempo is online.'),
        ('max', "Guys! I'm streaming right now, come watch!"),
        ('zoe', "I can't, I'm babysitting my little brother."),
        ('mia', 'Tempo, are you there? What are you doing?'),
        ('choice', 'Tell Mia what you are doing right now.',
         "I'm eating a sandwich and reading your messages.",
         ['I eating a sandwich and reading your messages.', "I'm eat a sandwich and read your messages."],
         "Right now -> am + verb-ing: I'm eating, (I'm) reading."),
        ('mia', "Haha same. I'm doing my homework, but it's so boring."),
        ('max', "Leo is playing with me on stream! We're losing badly lol"),
        ('choice', 'Ask Max a Wh- question: what game are they playing?',
         'What game are you playing?',
         ['What game you are playing?', 'What game do you playing?'],
         'Wh- word + are + you + verb-ing: What game are you playing?'),
        ('max', 'Space Farmers 3. Leo is crying because his cows are flying away.'),
        ('leo', 'THEY ARE NOT FLYING. THEY ARE FLOATING.'),
        ('choice', 'Ask Zoe a Yes / No question: is her little brother sleeping?',
         'Is your little brother sleeping now?',
         ['Does your little brother sleeping now?', 'Is your little brother sleep now?'],
         'Is + subject + verb-ing: Is he sleeping?'),
        ('zoe', "No, he isn't! He's painting the walls with ketchup."),
        ('zoe', 'Send help.'),
        ('choice', 'Look out of the window and tell everyone about the weather.',
         "Look! It's raining and the wind is blowing.",
         ['Look! It rains and the wind blows.', "Look! It's raining and the wind blowing."],
         "Look! means right now: it's raining, the wind is blowing (don't forget is)."),
        ('mia', 'Here too! My cat is hiding under my bed.'),
        ('choice', "Say that your parents aren't watching TV - they're cooking dinner.",
         "My parents aren't watching TV. They're cooking dinner.",
         ["My parents don't watching TV. They're cooking dinner.",
          "My parents isn't watching TV. They cooking dinner."],
         "They -> aren't + verb-ing, and they're cooking (they are)."),
        ('max', 'Ooh, what are they cooking?? Asking for a friend.'),
        ('choice', 'Answer Max: they are making pizza, and you are going downstairs now.',
         "They're making pizza! I'm going downstairs now. Bye!",
         ["They make pizza! I go downstairs now. Bye!", "They're make pizza! I'm go downstairs now. Bye!"],
         "Things happening now: they're making, I'm going (be + verb-ing)."),
        ('max', "NOOO I'm so jealous."),
        ('zoe', 'Enjoy, Tempo!'),
    ],
}

# ------------------------------------------------------------------ WORLD 3
CHATS['3'] = {
    'tense': 'past_simple', 'channel': 'general', 'time': '5:15 PM',
    'topic': 'The school trip to the castle museum',
    'rule': 'Reply in the Past Simple: finished actions in the past.',
    'steps': [
        ('system', 'Tempo is online.'),
        ('zoe', 'Did you see the school trip photos? Yesterday was SO fun.'),
        ('max', "I didn't go. I was sick :("),
        ('mia', 'Tempo, you came to the castle museum with us, right?'),
        ('choice', "Answer Mia: yes - and you loved the old swords.",
         'Yes, I did! I loved the old swords.',
         ['Yes, I was! I loved the old swords.', 'Yes, I went! I loveed the old swords.'],
         'A question with came / did is answered with did. love -> loved.'),
        ('max', 'Wait, what happened? Tell me everything!'),
        ('choice', 'Tell Max what happened to the bus.',
         'Our bus broke down, so we walked for an hour.',
         ['Our bus breaked down, so we walked for an hour.', 'Our bus broke down, so we walk for an hour.'],
         'break -> broke (irregular), walk -> walked.'),
        ('max', 'LOL'),
        ('zoe', 'And Leo lost his lunch in the river.'),
        ('leo', "It wasn't my fault! A duck took it!"),
        ('choice', 'Ask Leo a Wh- question: what did the duck do then?',
         'What did the duck do then?',
         ['What did the duck did then?', 'What the duck did then?'],
         'Wh- word + did + subject + base verb: What did it do?'),
        ('leo', 'It ate my sandwich and swam away.'),
        ('leo', 'I was so hungry all day.'),
        ('choice', 'Tell them your favourite part: the dark tower and a real knight\'s helmet.',
         "My favourite part was the dark tower. We saw a real knight's helmet!",
         ["My favourite part were the dark tower. We seed a real knight's helmet!",
          "My favourite part is the dark tower. We see a real knight's helmet!"],
         'Past: was (it), see -> saw (irregular).'),
        ('mia', "Me too!! But I didn't climb to the top. Too many stairs."),
        ('choice', 'Ask Max a Yes / No question: did he feel better in the evening?',
         'Max, did you feel better in the evening?',
         ['Max, did you felt better in the evening?', 'Max, were you feel better in the evening?'],
         'Did + you + base verb: did you feel (not felt).'),
        ('max', 'Yes, I did. I played video games all evening haha'),
        ('zoe', 'Of course you did xD'),
        ('choice', "Oh no! Say that you didn't finish the trip worksheet yesterday.",
         "Oh no, I didn't finish the trip worksheet yesterday!",
         ["Oh no, I didn't finished the trip worksheet yesterday!",
          "Oh no, I don't finish the trip worksheet yesterday!"],
         "Past negative: didn't + base verb: didn't finish."),
        ('mia', "Don't worry, I can help you tomorrow :)"),
        ('system', 'Mia went offline.'),
    ],
}

# ------------------------------------------------------------------ WORLD 4
CHATS['4'] = {
    'tense': 'future_simple', 'channel': 'party-planning', 'time': '6:30 PM',
    'topic': "Leo's birthday party next Saturday",
    'rule': "Reply in the Future Simple: will / won't + base verb.",
    'steps': [
        ('system', 'Tempo is online.'),
        ('leo', 'Big news: my birthday party is next Saturday!'),
        ('zoe', 'Yay! I will bring my famous cupcakes.'),
        ('max', 'I will bring... my appetite.'),
        ('choice', 'Promise Leo that you will come.',
         "I'll be there, I promise!",
         ['I will being there, I promise!', 'I will to be there, I promise!'],
         'will + base verb: will be (no -ing, no to).'),
        ('leo', 'Awesome! Will you help me with the music?'),
        ('choice', "Answer Leo's Yes / No question.",
         "Yes, I will. I'll make a great playlist.",
         ["Yes, I do. I'll make a great playlist.", "Yes, I will. I'll makes a great playlist."],
         "Will...? -> Yes, I will. And will + base verb: I'll make."),
        ('mia', 'Is the party outside? What if it rains?'),
        ('choice', 'Make a prediction: you think it will be sunny.',
         "Don't worry, I think it will be sunny.",
         ["Don't worry, I think it will is sunny.", "Don't worry, I think it wills be sunny."],
         'Predictions: will + be. Never wills or will is.'),
        ('max', "I think Leo's dog will eat all the cupcakes."),
        ('zoe', "He won't! I'll hide them."),
        ('choice', 'Ask Leo a Wh- question: what time will the party start?',
         'What time will the party start?',
         ['What time will start the party?', 'What time the party will start?'],
         'Wh- word + will + subject + verb: What time will the party start?'),
        ('leo', 'At four. My mum will order pizza too.'),
        ('choice', "Offer to come early and help Leo's mum with the decorations.",
         "I'll come early and help her with the decorations.",
         ["I'll coming early and help her with the decorations.",
          'I will came early and help her with the decorations.'],
         "Offers and quick decisions: I'll + base verb: I'll come."),
        ('leo', "Thanks, Tempo! You're the best."),
        ('choice', "Promise that you won't forget his present this time.",
         "I won't forget your present this time!",
         ["I willn't forget your present this time!", "I won't forgetting your present this time!"],
         "Negative: won't (= will not) + base verb: won't forget."),
        ('max', 'This time? What happened last time? lol'),
        ('leo', 'See you all on Saturday!'),
    ],
}

# ------------------------------------------------------------------ WORLD 5
CHATS['5'] = {
    'tense': 'mixed', 'channel': 'homework-help', 'time': '8:10 PM',
    'topic': 'The BIG grammar test tomorrow - all four tenses!',
    'rule': 'All four tenses! Look for the time words to choose.',
    'steps': [
        ('system', 'Tempo is online.'),
        ('mia', 'Tomorrow is the big grammar test. All four tenses!'),
        ('max', "I'm panicking right now."),
        ('zoe', 'What did you study yesterday, Tempo?'),
        ('choice', 'Answer Zoe: yesterday you studied the irregular verbs for two hours.',
         'Yesterday I studied the irregular verbs for two hours.',
         ['Yesterday I study the irregular verbs for two hours.',
          'Yesterday I am studying the irregular verbs for two hours.'],
         'Yesterday -> Past Simple: I studied.', 'past_simple'),
        ('mia', 'Smart. And what are you doing now?'),
        ('choice', 'Tell Mia what you are doing at this moment.',
         "Right now I'm making flashcards for the test.",
         ['Right now I make flashcards for the test.', 'Right now I made flashcards for the test.'],
         "Right now -> Present Progressive: I'm making.", 'present_progressive'),
        ('max', 'Can you share them? Pleeease'),
        ('choice', 'Promise Max that you will send them tonight.',
         "Sure! I'll send them to you tonight.",
         ["Sure! I sent them to you tonight.", "Sure! I'm send them to you tonight."],
         "A promise about later -> Future Simple: I'll send.", 'future_simple'),
        ('zoe', 'How do you remember all the rules?'),
        ('choice', 'Tell Zoe about your study habit.',
         'I usually say the rules out loud every evening.',
         ['I usually am saying the rules out loud every evening.',
          'I usually said the rules out loud every evening.'],
         'usually / every evening -> Present Simple: I say.', 'present_simple'),
        ('leo', 'Guys, does the test start at eight or nine?'),
        ('choice', "Answer Leo's question.",
         "It starts at eight. Don't be late!",
         ["It started at eight. Don't be late!", "It will starts at eight. Don't be late!"],
         'Timetables -> Present Simple: it starts.', 'present_simple'),
        ('mia', 'We can do this. Who will win tomorrow?'),
        ('choice', 'Answer Mia: you will! Nobody will stop you.',
         'We will! Nobody will stop us tomorrow.',
         ['We do! Nobody stops us tomorrow.', 'We will! Nobody will stopped us tomorrow.'],
         'Tomorrow -> Future Simple: will + base verb: will stop.', 'future_simple'),
        ('max', 'TEAM TEMPO!!!'),
        ('zoe', 'Good luck everyone!'),
    ],
}

TENSES = ['present_simple', 'present_progressive', 'past_simple', 'future_simple']


def build():
    out = {'friends': FRIENDS, 'chats': {}}
    for world, chat in CHATS.items():
        steps = []
        n_choices = 0
        for st in chat['steps']:
            kind = st[0]
            if kind == 'system':
                steps.append({'system': st[1]})
            elif kind == 'choice':
                _, situation, answer, wrong, explain, *rest = st
                tense = rest[0] if rest else chat['tense']
                assert tense in TENSES, (world, tense)
                assert len(wrong) == 2, (world, situation)
                opts = [answer] + wrong
                assert len(set(o.lower() for o in opts)) == 3, ('duplicate option', world, opts)
                for o in opts:
                    assert len(o) <= 72, ('option too long', len(o), o)
                assert len(explain) <= 90, ('explanation too long', explain)
                assert len(situation) <= 80, ('situation too long', situation)
                steps.append({'choice': {'situation': situation, 'answer': answer, 'wrong': wrong,
                                         'explain': explain, 'tense': tense}})
                n_choices += 1
            else:
                assert kind in FRIENDS, kind
                assert len(st[1]) <= 90, ('message too long', st[1])
                steps.append({'from': kind, 'text': st[1]})
        assert n_choices >= 6, (world, n_choices)
        out['chats'][world] = {k: v for k, v in chat.items() if k != 'steps'}
        out['chats'][world]['steps'] = steps
    path = os.path.join(ROOT, 'data', 'chats.json')
    with open(path, 'w') as f:
        json.dump(out, f, indent=1, ensure_ascii=False)
    print('chats:', {w: sum(1 for s in c['steps'] if 'choice' in s) for w, c in out['chats'].items()})


if __name__ == '__main__':
    build()
