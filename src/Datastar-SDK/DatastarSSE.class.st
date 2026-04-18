"
I am a Datastar SDK for Pharo/Smalltalk.

I implement the official Server-Sent Events specification from:
https://github.com/starfederation/datastar/blob/develop/sdk/ADR.md

Supported events:
- datastar-patch-elements
- datastar-patch-signals

Scripts are executed via patchElements with a <script> tag (as per spec).

See class side methods for the public API.!
"
Class {
	#name : 'DatastarSSE',
	#superclass : 'Object',
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'patch-signals' }
DatastarSSE class >> executeScript: jsCode [
	"Execute JavaScript (default: auto-remove after running)"
	^ self executeScript: jsCode options: Dictionary new
]

{ #category : 'execute-script' }
DatastarSSE class >> executeScript: jsCode autoRemove: autoRemove [
    "Execute JavaScript with optional auto-remove"
    | effect scriptHtml |
    effect := autoRemove ifTrue: [ ' data-effect="el.remove()"' ] ifFalse: [ '' ].
    scriptHtml := '<script type="application/javascript"', effect, '>', jsCode, '</script>'.
    ^ self patchElements: scriptHtml options: { #mode -> 'append'. #selector -> 'body' } asDictionary
]

{ #category : 'execute-script' }
DatastarSSE class >> executeScript: jsCode options: optionsDict [
    "Execute JavaScript via patchElements as per official spec"
    | scriptHtml effect attrs |
    effect := (optionsDict at: #autoRemove ifAbsent: [ true ])
        ifTrue: [ ' data-effect="el.remove()"' ]
        ifFalse: [ '' ].
    
    attrs := (optionsDict at: #attributes ifAbsent: [ #() ]) 
        inject: '' into: [ :s :attr | s , ' ' , attr ].
    
    scriptHtml := '<script type="application/javascript"', effect, attrs, '>', jsCode, '</script>'.
    
    "Build options with defaults, then override"
    ^ self patchElements: scriptHtml
        options: { 
            #mode -> 'append'. 
            #selector -> 'body'.
            #autoRemove -> (optionsDict at: #autoRemove ifAbsent: [ true ]).
            #attributes -> (optionsDict at: #attributes ifAbsent: [ #() ]) } asDictionary
]

{ #category : 'patch-elements' }
DatastarSSE class >> patchElements: htmlFragment [
    "Simple case: ID-based morph (default mode = outer)"
    ^ self patchElements: htmlFragment options: Dictionary new
]

{ #category : 'convenience' }
DatastarSSE class >> patchElements: htmlFragment mode: mode selector: selector [
	^ self patchElements: htmlFragment options: {
		#mode -> mode.
		#selector -> selector
	} asDictionary
]

{ #category : 'patch-elements' }
DatastarSSE class >> patchElements: htmlFragment options: aDictionary [
	"Full spec-compliant patchElements.
	 Supports: selector, mode, useViewTransition, namespace.
	 See official ADR for exact data: line format."
	| lines mode namespace |

	lines := OrderedCollection new.
	
	"Optional selector"
	(aDictionary at: #selector ifAbsent: [nil]) ifNotNil: [ :sel |
		lines add: 'selector ', sel ].
	
	"Mode (default outer)"
	mode := aDictionary at: #mode ifAbsent: ['outer'].
	(mode ~= 'outer' or: [mode = 'remove']) ifTrue: [
		lines add: 'mode ', mode ].
	
	"View transition"
	(aDictionary at: #useViewTransition ifAbsent: [false]) ifTrue: [
		lines add: 'useViewTransition true' ].
	
	"Namespace (default html)"
	namespace := aDictionary at: #namespace ifAbsent: ['html'].
	namespace ~= 'html' ifTrue: [
		lines add: 'namespace ', namespace ].
	
	"Elements lines - omitted for remove mode"
	(mode ~= 'remove' and: [ htmlFragment notNil and: [ htmlFragment notEmpty ] ]) ifTrue: [
    htmlFragment linesDo: [ :line |
        lines add: 'elements ', line ] ].
	
	^ self sendEvent: 'datastar-patch-elements'
		withDataLines: lines
		options: aDictionary
]

{ #category : 'convenience' }
DatastarSSE class >> patchElements: htmlFragment selector: selector [
	^ self patchElements: htmlFragment options: (Dictionary with: #selector -> selector)
]

{ #category : 'patch-signals' }
DatastarSSE class >> patchSignals: signals [
	"Patch signals - accepts Dictionary or raw JSON string"
	^ self patchSignals: signals options: Dictionary new
]

{ #category : 'patch-signals' }
DatastarSSE class >> patchSignals: signalsDict onlyIfMissing: aBoolean [
    "Patch signals only if they don't already exist"
    | json |
    json := STONJSON toString: signalsDict.
    ^ self sendEvent: 'datastar-patch-signals' 
        withDataLines: { 
            'onlyIfMissing ', (aBoolean ifTrue: ['true'] ifFalse: ['false']).
            'signals ', json }
]

{ #category : 'patch-signals' }
DatastarSSE class >> patchSignals: signals options: optionsDict [
    "RFC 7386 JSON Merge Patch for signals - safe version"
    | lines json safeObject |

    lines := OrderedCollection new.
    
    (optionsDict at: #onlyIfMissing ifAbsent: [false]) ifTrue: [
        lines add: 'onlyIfMissing true' ].
    
    safeObject := signals isString
        ifTrue: [ signals ]
        ifFalse: [ self safeJsonStringFor: signals ].
    
    json := STONJSON toString: safeObject.
    
    json linesDo: [ :line |
        lines add: 'signals ', line ].
    
    ^ self sendEvent: 'datastar-patch-signals'
        withDataLines: lines
        options: optionsDict
]

{ #category : 'signals-reading' }
DatastarSSE class >> readSignalsFrom: aZnRequest [
	"Read incoming signals from the browser (query param on GET or body on POST/PATCH/etc.)
	 Returns a Dictionary or empty on error."
	| datastarParam |
	datastarParam := aZnRequest uri queryAt: 'datastar' ifAbsent: [
		aZnRequest entity ifNotNil: [ aZnRequest entity string ] ifNil: [ '' ] ].
	
	datastarParam ifNil: [ ^ Dictionary new ].
	datastarParam ifEmpty: [ ^ Dictionary new ].
	
	^ [ STONJSON fromString: datastarParam urlDecoded ]
		on: Error
		do: [ :ex | Dictionary new ]
]

{ #category : 'patch-elements' }
DatastarSSE class >> removeElements: selector [
	"Convenience for removing elements by CSS selector"
	^ self patchElements: ''
		options: (Dictionary with: #mode -> 'remove' with: #selector -> selector)
]

{ #category : 'helper' }
DatastarSSE class >> safeJsonStringFor: anObject [
    "Recursively convert any object into something STONJSON can safely serialize to JSON.
     DateAndTime, Date, Time become strings. Collections are cleaned recursively."
    
    anObject ifNil: [ ^ nil ].
    (anObject isKindOf: Boolean) ifTrue: [ ^ anObject ].
    (anObject isKindOf: Number) ifTrue: [ ^ anObject ].
    (anObject isKindOf: String) ifTrue: [ ^ anObject ].
    (anObject isKindOf: Symbol) ifTrue: [ ^ anObject asString ].

    "Convert time objects to strings (this is the main fix)"
    (anObject isKindOf: DateAndTime) ifTrue: [ ^ anObject printString ].
    (anObject isKindOf: Date) ifTrue: [ ^ anObject yyyymmdd ].
    (anObject isKindOf: Time) ifTrue: [ ^ anObject print24 ].

    "Recurse into Dictionary"
    (anObject isKindOf: Dictionary) ifTrue: [
        | safeDict |
        safeDict := Dictionary new.
        anObject keysAndValuesDo: [ :key :value |
            safeDict at: key put: (self safeJsonStringFor: value) ].
        ^ safeDict ].

    "Recurse into any collection (Array, OrderedCollection, etc.)"
    (anObject isKindOf: SequenceableCollection) ifTrue: [
        ^ anObject collect: [ :each | self safeJsonStringFor: each ] ].

    "Fallback for anything else - turn it into a string"
    ^ anObject printString
]

{ #category : 'private' }
DatastarSSE class >> sendEvent: eventType withDataLines: dataLines [
    "Core method matching official SDK spec"
    ^ String streamContents: [ :s |
        s nextPutAll: 'event: '; nextPutAll: eventType; nextPutAll: String crlf.
        dataLines do: [ :line |
            s nextPutAll: 'data: '; nextPutAll: line; nextPutAll: String crlf ].
        s nextPutAll: String crlf ]
]

{ #category : 'private' }
DatastarSSE class >> sendEvent: eventType withDataLines: dataLines options: optionsDict [
	"Core method matching the official ADR exactly.
	 Always uses CRLF. Supports optional id and retry."
	^ String streamContents: [ :s |
		s nextPutAll: 'event: '; nextPutAll: eventType; nextPutAll: String crlf.
		
		(optionsDict at: #eventId ifAbsent: [nil]) ifNotNil: [ :id |
			s nextPutAll: 'id: '; nextPutAll: id asString; nextPutAll: String crlf ].
		
		(optionsDict at: #retry ifAbsent: [1000]) ~= 1000 ifTrue: [ :r |
			s nextPutAll: 'retry: '; nextPutAll: r asString; nextPutAll: String crlf ].
		
		dataLines do: [ :line |
			s nextPutAll: 'data: '; nextPutAll: line; nextPutAll: String crlf ].
		
		s nextPutAll: String crlf	"Blank line terminates the event"
	]
]

{ #category : 'response' }
DatastarSSE class >> streamingResponse: aBlock [
	"Portable SSE response for vanilla Pharo + Zinc using DatastarLiveEntity"
	| response entity |

	entity := DatastarLiveEntity updateBlock: [ :socketStream |
		[
			aBlock value: socketStream.
			socketStream flush
		] ensure: [ socketStream close ]
	].

	response := ZnResponse ok: entity.

	"Essential SSE headers (per ADR and best practices)"
	response headers
		at: 'Content-Type' put: 'text/event-stream; charset=utf-8';
		at: 'Cache-Control' put: 'no-cache';
		at: 'Connection' put: 'keep-alive';
		at: 'X-Accel-Buffering' put: 'no'.

	^ response
]

{ #category : 'tests' }
DatastarSSE class >> testPatchElements [
	| result |
	result := self patchElements: '<div id="clock">Hello from Pharo</div>' options: Dictionary new.
	Transcript show: result; cr.
	
	result := self patchElements: '<div id="clock">Hello</div>' 
		options: (Dictionary with: #mode -> 'inner' with: #selector -> '#target').
	Transcript show: result; cr.
	
	result := self removeElements: '#oldDiv'.
	Transcript show: result; cr.
	^ result
]
