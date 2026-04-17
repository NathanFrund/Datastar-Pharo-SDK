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
TestServer >> clockDemoHtml [
    ^ '<!DOCTYPE html>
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
<body data-signals="{&quot;counter&quot;: 0, &quot;lastUpdate&quot;: &quot;&quot;}">
    <h1>Datastar Clock + Counter Demo</h1>
    <div id="clock" class="clock">Waiting for updates...</div>
    <div class="counter">Counter: <span data-text="$.counter"></span></div>
    <div>Last update: <span data-text="$.lastUpdate"></span></div>
    <button data-on:click="@get(''/updates-clock'')">Start Clock Stream</button>

<script>
    document.addEventListener(''datastar-signal'', (e) => {
        console.log(''Signal received:'', e.detail);
    });
</script>

</body>
</html>'
]

{ #category : 'as yet unclassified' }
TestServer >> clockPage [
    ^ ZnResponse ok: (ZnEntity html: self clockDemoHtml)
]

{ #category : 'as yet unclassified' }
TestServer >> handleClockSDK [
    ^ DatastarSSE streamingResponse: [ :socketStream |
        | generator now |
        generator := DatastarGenerator on: socketStream.
        
        "Initial state"
        generator patchElements: '<div id="clock" class="clock">✅ Clock stream connected from Pharo...</div>'.
        generator patchSignals: { 
            #counter -> 0. 
            #lastUpdate -> 'Connected...' 
        }.
        
        [ true ] whileTrue: [
            now := DateAndTime now.
            
            generator patchElements: 
                '<div id="clock" class="clock">', now printString, '</div>'.
            
            generator patchSignals: { 
                #counter    -> (now asSeconds \\ 100).
                #lastUpdate -> now printString 
            } asDictionary.
            
            generator keepAlive.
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
