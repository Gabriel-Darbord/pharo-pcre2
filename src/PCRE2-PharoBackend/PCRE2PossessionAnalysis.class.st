"
Decides whether a repetition of one character can be made possessive, by reading what may follow it as PCRE2 does when it compiles. It walks the task list of the state that reaches the repetition, so each copy of a repeated group is judged by what follows that copy.

Each node answers possessionIn: with true or false once it settles the question, or nil to read on. enclosing chains the task lists around a nested match.
"
Class {
	#name : 'PCRE2PossessionAnalysis',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'greedy',
		'tasks',
		'enclosing',
		'enteredGroup',
		'callsSubroutines',
		'callsWholePattern',
		'questions',
		'steps',
		'longVerdicts'
	],
	#category : 'PCRE2-PharoBackend',
	#package : 'PCRE2-PharoBackend'
}

{ #category : 'private' }
PCRE2PossessionAnalysis >> allowsWith: aTaskList [
	"Whether the repetition could be made possessive if only this followed it. Every group that may be left out doubles these questions, so this gives up after a thousand of them, as PCRE2 does."

	| savedTasks savedEnclosing savedEntered verdict |
	questions := questions + 1.
	questions > 1000 ifTrue: [ ^ false ].
	savedTasks := tasks.
	savedEnclosing := enclosing.
	savedEntered := enteredGroup.
	tasks := aTaskList.
	enteredGroup := false.
	verdict := self decide.
	tasks := savedTasks.
	enclosing := savedEnclosing.
	enteredGroup := savedEntered.
	^ verdict
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> atAtomicEnd [
	"What comes after cannot make an atomic group or a lookaround give anything back."

	^ greedy and: [ enteredGroup not ]
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> atCaptureEnd [
	"A group that may be called from elsewhere can be followed by anything."

	callsSubroutines ifTrue: [ ^ false ].
	^ self atGroupEnd
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> atEnd [
	"Nothing is left here: this is the end of the pattern, of an atomic group or of a lookaround. PCRE2 makes an atomic group repeated possessively and without limit an ordinary one, so what follows it is read too."

	enclosing ifNil: [ ^ greedy and: [ callsWholePattern not ] ].
	(enclosing first isNotNil and: [ enclosing first first endsPossessiveLoop ]) ifTrue: [
			self leaveNestedMatch.
			^ self atGroupEnd ].
	^ self atAtomicEnd
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> atGroupEnd [
	"A lazy repetition is never made possessive across the end of its group."

	^ greedy ifFalse: [ false ]
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> atScriptRunEnd [
	"A run may have to give back characters of another script, which a single literal does not have."

	kind isLiteral ifFalse: [ ^ false ].
	^ self atGroupEnd
]

{ #category : 'accessing' }
PCRE2PossessionAnalysis >> callsSubroutines: aBoolean wholePattern: wholeBoolean [

	callsSubroutines := aBoolean.
	callsWholePattern := wholeBoolean
]

{ #category : 'testing' }
PCRE2PossessionAnalysis >> canPossess: aRepeatNode before: aTaskList within: enclosingTaskLists [
	"Whether nothing after this repetition can match what it would give back."

	| key verdicts verdict |
	aRepeatNode isPossessive ifTrue: [ ^ false ].
	aRepeatNode minimum = aRepeatNode maximum ifTrue: [ ^ false ].
	kind := aRepeatNode child characterKind ifNil: [ ^ false ].
	greedy := aRepeatNode greedy.
	tasks := aTaskList.
	enclosing := enclosingTaskLists.
	enteredGroup := false.
	verdicts := longVerdicts at: aRepeatNode ifAbsent: [ nil ].
	verdicts ifNotNil: [
			key := self contextKey.
			verdicts at: key ifPresent: [ :known | ^ known ] ].
	questions := 0.
	steps := 0.
	verdict := self decide.
	verdicts
		ifNil: [ steps > 50 ifTrue: [ longVerdicts at: aRepeatNode put: Dictionary new ] ]
		ifNotNil: [
				verdicts size < 1000 ifFalse: [ verdicts removeAll ].
				verdicts at: key put: verdict ].
	^ verdict
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> compareWith: aKind optional: aBoolean [
	"An item that has to match settles the question; one that may be left out leaves it to what comes after."

	(kind isDisjointFrom: aKind) ifFalse: [ ^ false ].
	^ aBoolean ifFalse: [ true ]
]

{ #category : 'private' }
PCRE2PossessionAnalysis >> contextKey [
	"What the answer depends on: the items that follow, here and around each nested match."

	| keys list around |
	keys := OrderedCollection new.
	list := tasks.
	around := enclosing.
	[
		[ list isNotNil ] whileTrue: [
				keys add: list first possessionKey.
				list := list second ].
		keys add: nil.
		around isNotNil ] whileTrue: [
			list := around first.
			around := around second ].
	^ keys asArray
]

{ #category : 'private' }
PCRE2PossessionAnalysis >> decide [

	| node verdict |
	[
		steps := steps + 1.
		verdict := tasks
			           ifNil: [ self atEnd ]
			           ifNotNil: [
					           node := tasks first.
					           tasks := tasks second.
					           node possessionIn: self ].
		verdict isNil and: [ steps < 100000 ] ] whileTrue.
	^ verdict == true
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> enter: branches end: anEndNode [
	"Every branch has to allow it. The last one is read on from here."

	| rest |
	rest := {
		        anEndNode.
		        tasks }.
	branches allButLastDo: [ :branch |
			(self allowsWith: {
					 branch.
					 rest }) ifFalse: [ ^ false ] ].
	enteredGroup := true.
	tasks := {
		         branches last.
		         rest }.
	^ nil
]

{ #category : 'accessing' }
PCRE2PossessionAnalysis >> forOneSearch [
	"An analysis that keeps the answers that took long to find, for the search that asks it."

	^ self copy startSearch
]

{ #category : 'private' }
PCRE2PossessionAnalysis >> leaveNestedMatch [
	"Read on after the nested match, as PCRE2 does past a group repeated possessively."

	tasks := enclosing first.
	enclosing := enclosing second
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> readFirst: nodes [

	nodes reverseDo: [ :node |
			tasks := {
				         node.
				         tasks } ].
	^ nil
]

{ #category : 'walking' }
PCRE2PossessionAnalysis >> readRepeat: aRepeatNode after: count [
	"Read what follows this many copies of a repeated group: the copies that must run, then those that may."

	| next loops |
	next := count + 1.
	count < aRepeatNode minimum ifFalse: [
			(aRepeatNode maximum isNil and: [ count > 0 ]) ifTrue: [
					aRepeatNode isPossessive ifFalse: [ ^ false ].
					aRepeatNode minimum < 2 ifTrue: [ self leaveNestedMatch ].
					^ nil ].
			count = aRepeatNode maximum ifTrue: [ ^ nil ] ].
	loops := aRepeatNode maximum isNil and: [ next >= aRepeatNode minimum ].
	(loops and: [ aRepeatNode isPossessive or: [ aRepeatNode child minimumLength = 0 and: [ aRepeatNode child isAtomicGroup not ] ] ])
		ifTrue: [ ^ false ].
	count < aRepeatNode minimum ifFalse: [
			aRepeatNode child isSkippable ifFalse: [ ^ false ].
			(self allowsWith: tasks) ifFalse: [ ^ false ] ].
	^ self readFirst: {
			  aRepeatNode child.
			  (PCRE2RepeatFrame new
				   repeat: aRepeatNode;
				   count: next) }
]

{ #category : 'initialization' }
PCRE2PossessionAnalysis >> startSearch [

	longVerdicts := IdentityDictionary new
]
