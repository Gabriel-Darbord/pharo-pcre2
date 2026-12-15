"
Engine for pcre2_dfa_match. It advances every alternative together instead of backtracking, and answers all the matches at a start position, shortest or longest first. It replaces only the search of its superclass, `allMatchesFrom:`; nested assertions still run through the inherited backtracking loop, as in PCRE2. It keeps the continuations a restarted match resumes from, so a match can span several subject chunks.
"
Class {
	#name : 'PCRE2DFAMatchEngine',
	#superclass : 'PCRE2MatchEngine',
	#instVars : [
		'shortest',
		'restartStates',
		'workspaceLimit',
		'endedAt'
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

{ #category : 'matching' }
PCRE2DFAMatchEngine >> advance: states at: position into: waiting results: results [
	"Run the states at this position until each has ended, failed or moved on."

	| seen state node key |
	seen := Set new.
	[ states isNotEmpty ] whileTrue: [
			workspaceLimit ifNotNil: [
				states size + waiting size > workspaceLimit ifTrue: [ PCRE2MatchError signal: (PCRE2 translateErrorCode: -43) ] ].
			state := states removeFirst.
			key := state dfaKey.
			(seen includes: key) ifFalse: [
					seen add: key.
					state tasks
						ifNil: [
								((results isEmpty or: [ results last position ~= position ]) and: [ self acceptsEndOf: state ]) ifTrue: [
										results add: state.
										shortest = true ifTrue: [ ^ self ] ] ]
						ifNotNil: [
								depthLimit ifNotNil: [
									state pendingDepth > depthLimit ifTrue: [ PCRE2MatchError signal: 'matching depth limit exceeded' ] ].
								steps := steps + 1.
								steps > limit ifTrue: [ PCRE2MatchError signal: 'match limit exceeded' ].
								node := state pop.
								state := self executeNode: node state: state.
								(abortedCode isNotNil or: [ partialState isNotNil ]) ifTrue: [ ^ self ].
								state ifNotNil: [ choices addFirst: state ].
								choices do: [ :next |
										next position = position
											ifTrue: [ states add: next ]
											ifFalse: [ (waiting at: next position ifAbsentPut: [ OrderedCollection new ]) add: next ] ].
								choices removeAll ] ] ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> allMatchesFrom: initialStates [
	"Advance all the states together, one subject position at a time, and answer the matches, longest first. When the subject ends in the middle, keep the states that had just arrived at that position: a restarted match goes on from them."

	| waiting results position arrived |
	waiting := Dictionary new.
	initialStates do: [ :state | (waiting at: state position ifAbsentPut: [ OrderedCollection new ]) add: state ].
	results := OrderedCollection new.
	choices := OrderedCollection new.
	endedAt := nil.
	position := nil.
	[ waiting isNotEmpty ] whileTrue: [
			position := waiting keys min.
			arrived := waiting removeKey: position.
			self matchesPartially ifTrue: [ restartStates := arrived collect: [ :state | state copy ] as: Array ].
			self advance: arrived at: position into: waiting results: results.
			(abortedCode isNotNil or: [ partialState isNotNil ]) ifTrue: [ ^ #(  ) ].
			(shortest = true and: [ results isNotEmpty ]) ifTrue: [ ^ results ] ].
	(endedAt isNotNil and: [ endedAt = position and: [ results isEmpty or: [ (self matchOptions bitAnd: PCRE2 partialHard) ~= 0 ] ] ])
		ifTrue: [
				self endPartially: restartStates first.
				^ #(  ) ].
	results := results reversed.
	"The end is asked of the longest match alone; the shorter ones come with it."
	^ (results isNotEmpty and: [ (self matchOptions bitAnd: PCRE2 endAnchored) ~= 0 and: [ results first position ~= subject size ] ])
		  ifTrue: [ #(  ) ]
		  ifFalse: [ results ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> atEnd: kind state: state if: aBlock [
	"Whether the subject ends here as this assertion asks, and what that means for a partial match."

	| saved holds hard |
	saved := endedAt.
	holds := aBlock value.
	hard := (self matchOptions bitAnd: PCRE2 partialHard) ~= 0.
	kind == #endLine ifFalse: [
			endedAt := saved.
			holds ifFalse: [ ^ nil ].
			hard ifFalse: [ ^ state ].
			self endPartially: state.
			^ nil ].
	holds ifFalse: [
			"The subject ends with the first half of a line terminator, which a hard partial match takes for the whole of it."
			(hard and: [ endedAt = state position and: [ state position < subject size ] ]) ifFalse: [ ^ nil ].
			endedAt := state position + 1.
			state position: state position + 1.
			^ state ].
	endedAt := saved.
	(hard and: [ state position = subject size ]) ifFalse: [ ^ state ].
	self notePartial: state.
	^ nil
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> autoPossess: repeat state: state [
	"A possessive repetition hides its shorter matches, so this decides which matches are answered."

	^ self canPossess: repeat state: state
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
PCRE2DFAMatchEngine >> endPartially: state [
	"The whole match ends here with a partial match, wherever in the pattern it is found."

	super noteEndOfSubject: state
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> executeNode: node state: state [

	node dfaError = 0 ifFalse: [ PCRE2MatchError signal: (PCRE2 translateErrorCode: node dfaError) ].
	^ node dfaExecuteIn: self state: state
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> matchCall: nested state: state [

	(self nestedMatchesOf: nested state: state) reverseDo: [ :result |
		self enqueue: (state copy
				 position: result position;
				 yourself) ].
	^ nil
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> matchNode: node state: state propagate: mode [
	"A group matched on its own takes its longest match. One the subject ends in ends the whole match."

	| nested results |
	nested := state copy
		          tasks: nil;
		          alternations: nil;
		          push: node;
		          yourself.
	results := self nestedMatchesOf: nested state: state.
	results ifEmpty: [ ^ nil ].
	^ results first
		  captures: state captures copy;
		  yourself
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> matchesPartially [

	^ (self matchOptions bitAnd: PCRE2 partialHard | PCRE2 partialSoft) ~= 0
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> nestedMatchesOf: nested state: state [
	"All the matches of a state run on its own. The anchoring, the shortest match and the refusal of an empty match are about the whole match only. A callout inside is told that the match starts where this one does."

	| savedChoices savedOptions savedShortest savedRestart savedEnclosing savedEnd |
	nested captures: (nested captures copy
			 at: 1 put: nested position;
			 yourself).
	savedChoices := choices.
	savedEnclosing := enclosingTasks.
	enclosingTasks := {
		                  state tasks.
		                  savedEnclosing }.
	savedOptions := matchOptions.
	savedShortest := shortest.
	savedRestart := restartStates.
	savedEnd := endedAt.
	shortest := false.
	matchOptions := self nestedOptions.
	^ [ self allMatchesFrom: { nested } ] ensure: [
			  choices := savedChoices.
			  enclosingTasks := savedEnclosing.
			  matchOptions := savedOptions.
			  shortest := savedShortest.
			  restartStates := savedRestart.
			  endedAt := savedEnd ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> noteEndOfSubject: state [
	"More text could let this state go on. That matters only once no state is left to go further."

	self matchesPartially ifTrue: [ endedAt := (endedAt ifNil: [ 0 ]) max: state position ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> noteUnfinished: state [

	(self matchOptions bitAnd: PCRE2 partialHard) ~= 0 ifTrue: [ self notePartial: state ]
]

{ #category : 'matching' }
PCRE2DFAMatchEngine >> noteUnfinishedTurn: state [
	"PCRE2 looks at the end of the subject only before the next turn."
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> possessGroup: node optional: optional state: state [
	"Match the group again and again, its longest match each time, until it fails or takes nothing."

	| turn next matched |
	turn := state.
	matched := optional.
	[
		next := self matchNode: node state: turn propagate: #possess.
		partialState ifNotNil: [ ^ nil ].
		next isNotNil and: [
				matched := true.
				next position > turn position ] ] whileTrue: [
			turn := state copy
				        position: next position;
				        yourself ].
	^ matched ifTrue: [ turn ]
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> possessRepeat: node state: state [

	^ state push: (PCRE2PossessiveRepeatFrame new repeat: node count: 0)
]

{ #category : 'optimization' }
PCRE2DFAMatchEngine >> readsGroupEnds [

	^ possession isNotNil
]

{ #category : 'accessing' }
PCRE2DFAMatchEngine >> restartStates [
	"The states a restarted match goes on from."

	^ restartStates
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
