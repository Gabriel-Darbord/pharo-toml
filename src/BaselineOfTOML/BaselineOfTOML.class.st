"
Load the reader and its SUnit tests.

Metacello new baseline: 'TOML'; repository: 'github://Gabriel-Darbord/toml-pharo:main/src'; load: 'Tests'.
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
			group: 'default' with: #( 'TOML' );
			group: 'Tests' with: #( 'TOML-Tests' ) ]
]
