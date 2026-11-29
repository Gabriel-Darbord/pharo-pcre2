"
Tests for PCRE2 partial matching.

Partial matching is PCRE2-specific: soft mode prefers a complete match when one exists, while hard mode reports a partial match when additional subject bytes could extend or change the match.
"
Class {
	#name : 'PCRE2PartialMatcherTest',
	#superclass : 'PCRE2FFITestCase',
	#category : 'PCRE2-Tests',
	#package : 'PCRE2-Tests'
}

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testCompleteMatchingIgnoresPartialResult [

	| regex |
	regex := 'abc' asPerlCompatibleRegex.
	regex addOptions: PCRE2 partialSoft.

	self deny: (regex matches: 'ab').
	self deny: (regex matchesPrefix: 'ab')
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testFullMatchingIgnoresPartialOptions [
	"A full match is never partial, and PCRE2 refuses partial matching anchored at the end, so matches: leaves the partial options out."

	| regex |
	regex := 'ab+' asPerlCompatibleRegex.
	regex addOptions: PCRE2 partialHard.
	self assert: (regex matches: 'abb').
	self deny: (regex matches: 'a').
	regex := 'a|ab' asPerlCompatibleRegex.
	regex addOptions: PCRE2 partialSoft.
	self assert: (regex matches: 'ab').
	self deny: (regex matches: 'abc')
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testHardPartialMatchCanPreferExtendableCompleteMatch [

	| match |
	match := 'ab+' asPerlCompatibleRegex findHardPartialMatch: 'ab'.

	self assert: match isPartial.
	self deny: match isComplete.
	self assert: match readMatch equals: 'ab'
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testPartialMatchDecodesUTF8Subject [

	| match |
	match := 'éclair' asPerlCompatibleRegex findPartialMatch: 'éc'.

	self assert: match isPartial.
	self assert: match readMatch equals: 'éc'
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testPartialMatchReturnsNilWhenNoMatchCanStart [

	self assert: ('abc' asPerlCompatibleRegex findPartialMatch: 'ax') equals: nil
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testPartialMatchWorksWithDefaultJITCompiler [

	| match regex |
	regex := 'abc' asPerlCompatibleRegex.
	match := regex findPartialMatch: 'ab'.

	self assert: match isPartial.
	self assert: match readMatch equals: 'ab'
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testPartialOptionValidation [

	| regex options |
	regex := 'abc' asPerlCompatibleRegex.
	regex addOptions: PCRE2 partialHard.

	options := regex optionsWithPartialOption: PCRE2 partialSoft.
	self assert: (options bitAnd: PCRE2 partialSoft) equals: PCRE2 partialSoft.
	self assert: (options bitAnd: PCRE2 partialHard) equals: 0.
	self
		should: [ regex optionsWithPartialOption: PCRE2 noJIT ]
		raise: Error
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'Partial matching option must be') ]
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testSoftPartialMatch [

	| match |
	match := 'abc' asPerlCompatibleRegex findPartialMatch: 'ab'.

	self deny: match equals: nil.
	self assert: match isPartial.
	self deny: match isComplete.
	self assert: match resultCode equals: PCRE2 errorPartial.
	self assert: match readMatch equals: 'ab'
]

{ #category : 'tests' }
PCRE2PartialMatcherTest >> testSoftPartialMatchPrefersCompleteMatch [

	| match |
	match := 'ab+' asPerlCompatibleRegex findSoftPartialMatch: 'ab'.

	self deny: match isPartial.
	self assert: match isComplete.
	self assert: match readMatch equals: 'ab'
]
