"
I provide a clean, fluent interface for sending Datastar SSE events.

Example usage:

    generator := DatastarGenerator on: socketStream.
    generator 
        patchElements: htmlFragment;
        patchSignals: signalsDict;
        executeScript: 'console.log(""Hello from Pharo"")'.

See DatastarSSE for the low-level implementation.
"
Class {
	#name : 'DatastarGenerator',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'instance creation' }
DatastarGenerator class >> on: aSocketStream [
	^ self new stream: aSocketStream
]

{ #category : 'public api' }
DatastarGenerator >> executeScript: jsCode [
	^ self executeScript: jsCode options: Dictionary new
]

{ #category : 'public api' }
DatastarGenerator >> executeScript: jsCode options: optionsDict [
	| scriptHtml effect attrs |
	effect := (optionsDict at: #autoRemove ifAbsent: [true])
		ifTrue: [ ' data-effect="el.remove()"' ]
		ifFalse: [ '' ].
	
	attrs := (optionsDict at: #attributes ifAbsent: [#()]) 
		inject: '' into: [ :s :attr | s , ' ' , attr ].
	
	scriptHtml := '<script type="application/javascript"', effect, attrs, '>', jsCode, '</script>'.
	
	self patchElements: scriptHtml 
		options: ({
			#mode -> 'append'.
			#selector -> 'body'
		} asDictionary merge: optionsDict)
]

{ #category : 'public api' }
DatastarGenerator >> keepAlive [
    stream nextPutAll: ': keep-alive'; nextPutAll: String crlf; nextPutAll: String crlf.
    stream flush
]

{ #category : 'public api' }
DatastarGenerator >> patchElements: htmlFragment [
	^ self patchElements: htmlFragment options: Dictionary new
]

{ #category : 'public api' }
DatastarGenerator >> patchElements: htmlFragment options: aDictionary [
	| lines |
	lines := OrderedCollection new.
	
	(aDictionary at: #selector ifAbsent: [nil]) ifNotNil: [ :sel |
		lines add: 'selector ', sel ].
	
	(aDictionary at: #mode ifAbsent: ['outer']) ~= 'outer' ifTrue: [ :m |
		lines add: 'mode ', m ].
	
	(aDictionary at: #useViewTransition ifAbsent: [false]) ifTrue: [
		lines add: 'useViewTransition true' ].
	
	(aDictionary at: #namespace ifAbsent: ['html']) ~= 'html' ifTrue: [ :ns |
		lines add: 'namespace ', ns ].
	
	(htmlFragment isNotNil and: [ htmlFragment isNotEmpty ]) ifTrue: [
		htmlFragment linesDo: [ :line |
			lines add: 'elements ', line ] ].
	
	self sendEvent: 'datastar-patch-elements' 
		withDataLines: lines 
		options: aDictionary
]

{ #category : 'public api' }
DatastarGenerator >> patchSignals: signals [
	^ self patchSignals: signals options: Dictionary new
]

{ #category : 'public api' }
DatastarGenerator >> patchSignals: signals options: optionsDict [
    "Delegate to DatastarSSE for safe JSON handling and correct formatting"
    | eventString |
    eventString := DatastarSSE patchSignals: signals options: optionsDict.
    stream nextPutAll: eventString.
    stream flush
]

{ #category : 'public api' }
DatastarGenerator >> removeElements: selector [
	self patchElements: nil 
		options: (Dictionary with: #mode -> 'remove' with: #selector -> selector)
]

{ #category : 'core' }
DatastarGenerator >> sendEvent: eventType withDataLines: dataLines options: optionsDict [
	"Low-level send - delegates to DatastarSSE"
	| eventString |
	eventString := DatastarSSE 
		sendEvent: eventType 
		withDataLines: dataLines 
		options: optionsDict.
	
	stream nextPutAll: eventString.
	stream flush
]

{ #category : 'accessing' }
DatastarGenerator >> stream: aSocketStream [
	stream := aSocketStream
]
