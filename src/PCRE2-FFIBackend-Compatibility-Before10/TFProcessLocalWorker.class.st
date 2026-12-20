"
Pharo 10's runner that calls out on the worker of the current process, for Pharo 9.

The worker is held in a ProcessLocalVariable, so that a process can call the same function on another native thread. A process that sets none calls out on the default worker, TFSameThreadRunner's unique instance unless defaultWorker: gives another.
"
Class {
	#name : 'TFProcessLocalWorker',
	#superclass : 'TFRunner',
	#instVars : [
		'defaultWorker'
	],
	#classInstVars : [
		'worker'
	],
	#category : 'PCRE2-FFIBackend-Compatibility-Before10',
	#package : 'PCRE2-FFIBackend-Compatibility-Before10'
}

{ #category : 'initialization' }
TFProcessLocalWorker class >> initialize [

	worker := ProcessLocalVariable new
]

{ #category : 'accessing' }
TFProcessLocalWorker class >> worker [

	^ worker value
]

{ #category : 'accessing' }
TFProcessLocalWorker class >> worker: aWorker [

	worker value: aWorker
]

{ #category : 'accessing' }
TFProcessLocalWorker >> defaultWorker [

	^ defaultWorker ifNil: [ TFSameThreadRunner uniqueInstance ]
]

{ #category : 'accessing' }
TFProcessLocalWorker >> defaultWorker: aWorker [

	defaultWorker := aWorker
]

{ #category : 'executing' }
TFProcessLocalWorker >> invokeFunction: aTFExternalFunction withArguments: aCollection [

	^ self worker invokeFunction: aTFExternalFunction withArguments: aCollection
]

{ #category : 'private' }
TFProcessLocalWorker >> primitivePerformWorkerCall: aTFExternalFunction withArguments: argumentHolder withReturnHolder: aReturnHolder usingSemaphore: anInteger [
	"The worker calls out, never the receiver."

	self error: 'Should not arrive here'
]

{ #category : 'executing' }
TFProcessLocalWorker >> worker [

	^ self class worker ifNil: [ self defaultWorker ]
]
