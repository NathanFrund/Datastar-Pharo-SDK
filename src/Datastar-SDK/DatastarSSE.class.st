"
I implement the Datastar SDK specification for Server-Sent Events.

Specification:
- ""Patch"" prefix for non-idempotent operations
- ""Elements"" (not ""Fragments"") for complete HTML elements
- RFC 7386 JSON Merge Patch for signal updates

Events:
- patchElements:   Patch HTML elements into the DOM
- patchSignals:    Patch signals using RFC 7386 JSON Merge Patch
- executeScript:   Execute JavaScript in the browser
"
Class {
	#name : 'DatastarSSE',
	#superclass : 'Object',
	#category : 'Datastar-SDK',
	#package : 'Datastar-SDK'
}

{ #category : 'patch-signals' }
DatastarSSE class >> executeScript: jsCode [
    "Convenience - injects a script tag that auto-removes"
    | scriptHtml |
    scriptHtml := '<script type="application/javascript" data-effect="el.remove()">', jsCode, '</script>'.
    ^ self patchElements: scriptHtml options: { #mode -> 'append'. #selector -> 'body' } asDictionary
]

{ #category : 'execute-script' }
DatastarSSE class >> executeScript: jsCode autoRemove: autoRemove [
    "Execute JavaScript with optional auto-remove"
    | effect scriptHtml |
    effect := autoRemove ifTrue: [ ' data-effect="el.remove()"' ] ifFalse: [ '' ].
    scriptHtml := '<script type="application/javascript"', effect, '>', jsCode, '</script>'.
    ^ self patchElements: scriptHtml options: { #mode -> 'append'. #selector -> 'body' } asDictionary
]

{ #category : 'patch-elements' }
DatastarSSE class >> patchElements: htmlFragment [
    "Simple case: ID-based morph (default mode = outer)"
    ^ self patchElements: htmlFragment options: Dictionary new
]

{ #category : 'patch-elements' }
DatastarSSE class >> patchElements: htmlFragment options: aDictionary [
    | lines mode |
    lines := OrderedCollection new.
    
    (aDictionary at: #selector ifAbsent: [ nil ]) ifNotNil: [ :sel |
        lines add: 'selector ', sel ].
    
    mode := aDictionary at: #mode ifAbsent: [ 'outer' ].
    mode ~= 'outer' ifTrue: [ lines add: 'mode ', mode ].
    
    (aDictionary at: #useViewTransition ifAbsent: [ false ]) ifTrue: [
        lines add: 'useViewTransition true' ].
    
    "Multi-line support: each line of HTML gets its own 'data: elements ' line"
    htmlFragment linesDo: [ :line |
        lines add: 'elements ', line ].
    
    ^ self sendEvent: 'datastar-patch-elements' withDataLines: lines
]

{ #category : 'patch-signals' }
DatastarSSE class >> patchSignals: signalsDict [
    "Patch signals using RFC 7386 JSON Merge Patch"
    | json |
    json := STONJSON toString: signalsDict.
    ^ self sendEvent: 'datastar-patch-signals' withDataLines: { 'signals ', json }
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

{ #category : 'patch-elements' }
DatastarSSE class >> removeElements: selector [
    "Remove elements matching CSS selector"
    ^ self patchElements: '' options: { #mode -> 'remove'. #selector -> selector } asDictionary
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

{ #category : 'response' }
DatastarSSE class >> streamingResponse: aBlock [
    "Minimal vanilla Pharo SSE streaming - works without ZnStreamingEntity or ZnMimeType"
    | response entity |

    entity := DatastarLiveEntity updateBlock: [ :socketStream |
        [
            aBlock value: socketStream.
            socketStream flush
        ] ensure: [ socketStream close ]
    ].

    response := ZnResponse ok: entity.

    "Essential SSE headers"
    response headers
        at: 'Content-Type' put: 'text/event-stream; charset=utf-8';
        at: 'Cache-Control' put: 'no-cache';
        at: 'Connection' put: 'keep-alive';
        at: 'X-Accel-Buffering' put: 'no'.

    ^ response
]
