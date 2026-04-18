Class {
	#name : 'BaselineOfDatastarSDK',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfDatastarSDK',
	#package : 'BaselineOfDatastarSDK'
}

{ #category : 'baselines' }
BaselineOfDatastarSDK >> baseline: spec [

	<baseline>
	spec for: #common do: [ "Dependencies"
			spec baseline: 'ZincHTTPComponents' with: [
					spec repository: 'github://svenvc/zinc/repository'.
					spec version: #stable ].

			"Packages"
			spec
				package: 'Datastar-SDK'
				with: [ spec requires: #( 'ZincHTTPComponents' ) ].

			spec
				package: 'Datastar-Tests'
				with: [ spec requires: #( 'Datastar-SDK' ) ].

			spec
				package: 'Datastar-Examples'
				with: [ spec requires: #( 'Datastar-SDK' ) ].

			"Groups"
			spec
				group: 'Core' with: #( 'Datastar-SDK' );
				group: 'Tests' with: #( 'Datastar-Tests' );
				group: 'Examples' with: #( 'Datastar-Examples' );
				group: 'default' with: #( 'Core' );
				group: 'all' with: #( 'Core' 'Tests' 'Examples' ) ]
]
