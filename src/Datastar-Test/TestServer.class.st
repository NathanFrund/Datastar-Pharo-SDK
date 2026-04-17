Class {
	#name : 'TestServer',
	#superclass : 'Object',
	#instVars : [
		'server'
	],
	#category : 'Datastar-Test',
	#package : 'Datastar-Test'
}

{ #category : 'as yet unclassified' }
TestServer >> clockPage [
    ^ ZnResponse ok: (ZnEntity html: '<!DOCTYPE html>
<html>
<head>
    <title>Datastar Clock Demo</title>
    <script type="module" src="https://cdn.jsdelivr.net/gh/starfederation/datastar@v1.0.0-RC.7/bundles/datastar.js"></script>
    <style>
        body { font-family: monospace; text-align: center; padding: 50px; background: #0a0e27; color: #00ffcc; }
        .clock { font-size: 3em; padding: 20px; background: #1a1f3a; border-radius: 10px; margin: 20px; }
        .counter { font-size: 2em; color: #ff6b6b; }
    </style>
</head>
<body data-signals="{ &quot;counter&quot;: 0, &quot;lastUpdate&quot;: &quot;&quot; }">
    <h1>Datastar Clock + Counter Demo</h1>
    <div id="clock" class="clock">Waiting for updates...</div>
    <div class="counter">Counter: <span data-text="$.counter"></span></div>
    <div>Last update: <span data-text="$.lastUpdate"></span></div>
    <button data-on:click="@get(''/updates-clock'')">Start Clock Stream</button>
</body>
</html>')
]

{ #category : 'as yet unclassified' }
TestServer >> handleClockSDK [
    ^ DatastarSSE streamingResponse: [ :stream |
        "Initial message"
        stream nextPutAll: (DatastarSSE patchElements: 
            '<div id="clock" class="clock">✅ Clock stream connected - first tick soon...</div>').
        stream flush.
        
        [ true ] whileTrue: [
            | timeHtml |
            timeHtml := '<div id="clock" class="clock">', DateAndTime now printString, '</div>'.
            
            stream nextPutAll: (DatastarSSE patchElements: timeHtml).
            
            stream nextPutAll: (DatastarSSE patchSignals: {
                #counter -> (DateAndTime now asSeconds \\ 100).
                #lastUpdate -> DateAndTime now asString
            } asDictionary).
            
            "Heartbeat"
            stream nextPutAll: ': keep-alive'; nextPutAll: String crlf; nextPutAll: String crlf.
            
            stream flush.
            (Delay forSeconds: 1) wait.
        ] ]
]

{ #category : 'as yet unclassified' }
TestServer >> handleRequest: request [
    | path |
    path := request uri pathPrintString.

    "Static HTML pages"
    path = '/clock' ifTrue: [ ^ self clockPage ].

    "SSE streaming endpoints"
    path = '/updates-clock' ifTrue: [ ^ self handleClockSDK ].

    ^ ZnResponse notFound: request uri
]

{ #category : 'public' }
TestServer >> startOn: aPort [
    server := ZnServer on: aPort.
    server delegate: self.
    server start.
    Transcript show: 'Datastar test server started on port ', aPort asString; cr.
]

{ #category : 'accessing' }
TestServer >> stop [
    server ifNotNil: [ server stop ].
    Transcript show: 'Datastar test server stopped'; cr.
]
