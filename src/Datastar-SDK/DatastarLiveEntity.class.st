Class {
	#name : 'DatastarLiveEntity',
	#superclass : 'Object',
	#instVars : [
		'updateBlock'
	],
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'accessing' }
DatastarLiveEntity class >> updateBlock: aBlock [
    ^ self new updateBlock: aBlock
]

{ #category : 'accessing' }
DatastarLiveEntity >> contentLength [
    ^ nil  "Important: infinite stream"
]

{ #category : 'accessing' }
DatastarLiveEntity >> contentType [
    ^ 'text/event-stream; charset=utf-8'
]

{ #category : 'accessing' }
DatastarLiveEntity >> updateBlock: aBlock [
    updateBlock := aBlock
]

{ #category : 'writing' }
DatastarLiveEntity >> writeOn: aStream [
    "Zinc calls this with the socket stream"
    updateBlock value: aStream
]
