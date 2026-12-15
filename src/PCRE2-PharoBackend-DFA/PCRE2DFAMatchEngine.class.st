"
Engine for pcre2_dfa_match. It advances every alternative together instead of backtracking, and answers all the matches at a start position, shortest or longest first. It replaces only the search of its superclass, `allMatchesFrom:`; nested assertions still run through the inherited backtracking loop, as in PCRE2. It keeps the continuations a restarted match resumes from, so a match can span several subject chunks.
"
Class {
	#name : 'PCRE2DFAMatchEngine',
	#superclass : 'PCRE2MatchEngine',
	#instVars : [
		'shortest',
		'autoPossessEnabled',
		'suppressPossession',
		'restartStates',
		'currentState',
		'workspaceLimit'
	],
	#category : 'PCRE2-PharoBackend-DFA',
	#package : 'PCRE2-PharoBackend-DFA'
}

{ #category : 'accessing' }
PCRE2DFAMatchEngine >> acceptsEndOf: aState [
	"When every match is wanted, PCRE2 asks of the longest alone that it end where the subject does, which allMatchesFrom: checks."

	^ shortest = true
		  ifTrue: [ super acceptsEndOf: aState ]
		  ifFalse: [ self acceptsLengthOf: aState ]
]

{ #category : 'as yet unclassified' }
PCRE2DFAMatchEngine >> allMatches: initialState [

	^ self allMatchesFrom: { initialState }
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> allMatchesFrom: initialStates [

	| seen queue results key state node savedCurrent |
	seen := Set new.
	queue := initialStates asOrderedCollection.
	results := OrderedCollection new.
	choices := OrderedCollection new.
	[ queue isNotEmpty ] whileTrue: [
			workspaceLimit ifNotNil: [ queue size > workspaceLimit ifTrue: [ PCRE2MatchError signal: (PCRE2 translateErrorCode: -43) ] ].
			state := queue removeFirst.
			key := state dfaKey.
			(seen includes: key) ifFalse: [
					seen add: key.
					state tasks
						ifNil: [
								(state position = subject size and: [ (self matchOptions bitAnd: PCRE2 partialHard | PCRE2 partialSoft) ~= 0 ]) ifTrue: [
										restartStates ifNil: [ restartStates := OrderedCollection new ].
										restartStates add: state copy ].
								(self acceptsEndOf: state) ifTrue: [
									(results anySatisfy: [ :previous | previous position = state position ]) ifFalse: [ results add: state ] ] ]
						ifNotNil: [
								depthLimit ifNotNil: [
									state pendingDepth > depthLimit ifTrue: [ PCRE2MatchError signal: 'matching depth limit exceeded' ] ].
								steps := steps + 1.
								steps > limit ifTrue: [ PCRE2MatchError signal: 'match limit exceeded' ].
								savedCurrent := currentState.
								currentState := state copy.
								node := state pop.
								[ state := self executeNode: node state: state ] ensure: [ currentState := savedCurrent ].
								state ifNotNil: [ queue add: state ].
								abortedCode ifNotNil: [ ^ #(  ) ].
								queue addAll: choices.
								choices removeAll ] ] ].
	results := results sorted: [ :left :right | left position > right position ].
	"The end is asked of the longest match alone; the shorter ones come with it."
	^ (results isNotEmpty and: [ (self matchOptions bitAnd: PCRE2 endAnchored) ~= 0 and: [ results first position ~= subject size ] ])
		  ifTrue: [ #(  ) ]
		  ifFalse: [ results ]
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> autoPossess: repeat state: state [

	| link predicate literal |
	(autoPossessEnabled = true and: [ suppressPossession ~= true and: [ repeat greedy and: [ repeat child canAutoPossess ] ] ])
		ifFalse: [ ^ false ].
	link := state tasks.
	literal := repeat child literalCharacter.
	[ link isNotNil ] whileTrue: [
			link first maximumLength = 0 ifFalse: [
					literal ifNil: [ ^ false ].
					predicate := link first startPredicate.
					predicate ifNil: [ ^ false ].
					((PCRE2UnicodeData equivalents: literal asInteger) anySatisfy: [ :code | predicate value: (PCRE2CodeUnit fromInteger: code) ])
						ifTrue: [ ^ false ].
					link first minimumLength > 0 ifTrue: [ ^ true ] ].
			link := link second ].
	^ true
]

{ #category : 'accessing' }
PCRE2DFAMatchEngine >> autoPossessEnabled: boolean [

	autoPossessEnabled := boolean
]

{ #category : 'callouts' }
PCRE2DFAMatchEngine >> callout: site state: state [

	| eventState result |
	eventState := state copy
		              captures: (Array new: state captures size withAll: PCRE2 unsetOffset);
		              lastCapture: 0.
	eventState captures at: 1 put: state captures first.
	calloutFlags := 0.
	result := super callout: site state: eventState.
	^ result ifNotNil: [ state ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> executeNode: node state: state [

	| result hard |
	node dfaError = 0 ifFalse: [ PCRE2MatchError signal: (PCRE2 translateErrorCode: node dfaError) ].
	hard := (self matchOptions bitAnd: PCRE2 partialHard) ~= 0.
	state position = subject size ifTrue: [
			(node isKindOf: PCRE2LookbehindNode) ifTrue: [
					self notePartial: state.
					hard ifTrue: [ ^ nil ] ].
			(node isKindOf: PCRE2AssertionNode) ifTrue: [
					(#( wordBoundary notWordBoundary ) includes: node kind) ifTrue: [ self notePartial: state ].
					((#( endLine endSubject endBeforeFinalNewline ) includes: node kind) and: [ hard ]) ifTrue: [
							self notePartial: state.
							^ nil ] ] ].
	result := node executeIn: self state: state.
	^ result
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> matchNode: node state: state propagate: mode [
	"An atomic or possessive group takes its longest match, whatever the options ask of the whole match."

	| savedChoices savedOptions savedShortest nested results savedRestart nestedRestart |
	mode = #atomic ifFalse: [ mode = #possess ifFalse: [ ^ super matchNode: node state: state propagate: mode ] ].
	savedChoices := choices.
	savedOptions := matchOptions.
	savedShortest := shortest.
	savedRestart := restartStates.
	restartStates := nil.
	shortest := false.
	matchOptions := self nestedOptions.
	nested := state copy
		          tasks: nil;
		          alternations: nil;
		          push: node.
	[
		results := self allMatches: nested.
		nestedRestart := restartStates ] ensure: [
			choices := savedChoices.
			matchOptions := savedOptions.
			shortest := savedShortest.
			restartStates := savedRestart ].
	nestedRestart ifNotNil: [
			restartStates ifNil: [ restartStates := OrderedCollection new ].
			(mode = #possess or: [ node isKindOf: PCRE2RepeatNode ])
				ifTrue: [
						nestedRestart do: [ :continuation |
								continuation appendTasks: state tasks.
								restartStates add: continuation ] ]
				ifFalse: [
						((nestedRestart anySatisfy: [ :continuation | continuation tasks isNotNil ]) and: [ currentState isNotNil ]) ifTrue: [
							restartStates add: (currentState copy position: subject size) ] ] ].
	^ results ifNotEmpty: [ results first ] ifEmpty: [ nil ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> notePartial: state [

	| continuation |
	super notePartial: state.
	(partialState isNil or: [ currentState isNil ]) ifTrue: [ ^ self ].
	continuation := ((currentState tasks first isKindOf: PCRE2GraphemeNode) and: [ state position > currentState position ])
		                ifTrue: [ state copy ]
		                ifFalse: [ currentState copy ].
	restartStates ifNil: [ restartStates := OrderedCollection new ].
	(restartStates anySatisfy: [ :previous |
			 previous dfaKey = continuation dfaKey or: [
					 previous tasks isNotNil and: [
						 (previous tasks first isKindOf: PCRE2LookbehindNode) and: [ previous tasks second == continuation tasks ] ] ] ]) ifFalse: [
		restartStates add: continuation ]
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> possessRepeat: node state: state [

	| saved result |
	saved := suppressPossession.
	suppressPossession := true.
	[ result := self matchNode: node state: state propagate: #possess ] ensure: [ suppressPossession := saved ].
	result ifNil: [ ^ nil ].
	result
		tasks: state tasks;
		alternations: state alternations.
	^ result
]

{ #category : 'as yet unclassified' }
PCRE2DFAMatchEngine >> restartStates [

	^ (restartStates ifNil: [ #(  ) ]) collect: [ :state | state copy restartAfter: subject size ]
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> scansRepeats [

	^ false
]

{ #category : 'accessing' }
PCRE2DFAMatchEngine >> shortest: boolean [

	shortest := boolean
]

{ #category : 'accessing' }
PCRE2DFAMatchEngine >> workspaceLimit: size [

	workspaceLimit := size
]
