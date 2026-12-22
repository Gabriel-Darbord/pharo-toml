"
Load the reader and its SUnit tests.
"
Class {
	#name : 'BaselineOfTOML',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfTOML',
	#package : 'BaselineOfTOML'
}

{ #category : 'baselines' }
BaselineOfTOML >> baseline: spec [

	<baseline>

	spec for: #common do: [
		spec
			package: 'TOML';
			package: 'TOML-Tests' with: [ spec requires: #( 'TOML' ) ];
			group: 'default' with: #( 'TOML' 'TOML-Tests' ) ]
]
