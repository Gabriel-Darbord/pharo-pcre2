"
What the C binding uses of Pharo 10 and later, for Pharo 9: TFProcessLocalWorker, the runner a PCRE2 library calls out on. The baseline loads it on Pharo 9 with PCRE2-FFIBackend.
"
Class {
	#name : 'ManifestPCRE2FFIBackendCompatibilityBefore10',
	#superclass : 'PackageManifest',
	#category : 'PCRE2-FFIBackend-Compatibility-Before10-Manifest',
	#package : 'PCRE2-FFIBackend-Compatibility-Before10',
	#tag : 'Manifest'
}

{ #category : 'formatting' }
ManifestPCRE2FFIBackendCompatibilityBefore10 class >> formatter [

	^ ManifestBaselineOfPCRE2 formatter
]
