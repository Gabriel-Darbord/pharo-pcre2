"
What the tools use of Pharo 10 and later, for Pharo 9: SpAbstractPresenter>>open and build, which Pharo 9 names openWithSpec and buildWithSpec. The baseline loads it on Pharo 9 only.
"
Class {
	#name : 'ManifestPCRE2CompatibilityBefore10',
	#superclass : 'PackageManifest',
	#category : 'PCRE2-Compatibility-Before10-Manifest',
	#package : 'PCRE2-Compatibility-Before10',
	#tag : 'Manifest'
}

{ #category : 'formatting' }
ManifestPCRE2CompatibilityBefore10 class >> formatter [

	^ ManifestBaselineOfPCRE2 formatter
]
