Class {
	#name : 'DatastarLiveEntityTest',
	#superclass : 'TestCase',
	#category : 'Datastar-Tests',
	#package : 'Datastar-Tests'
}

{ #category : 'tests' }
DatastarLiveEntityTest >> testContentLengthIsNil [
    | entity |
    entity := DatastarLiveEntity updateBlock: [ :stream | ].
    self assert: entity contentLength isNil.
]

{ #category : 'tests' }
DatastarLiveEntityTest >> testContentType [
    | entity |
    entity := DatastarLiveEntity updateBlock: [ :stream | ].
    "Compare against the object, not just a string"
    self assert: entity contentType equals: (ZnMimeType fromString: 'text/event-stream').
]

{ #category : 'tests' }
DatastarLiveEntityTest >> testWriteOn [
    | entity stream |
    stream := WriteStream on: String new.
    "Create an entity that writes 'hello' when triggered"
    entity := DatastarLiveEntity updateBlock: [ :s | s nextPutAll: 'hello' ].
    
    entity writeOn: stream.
    
    self assert: stream contents equals: 'hello'.
]
