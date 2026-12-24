"
Load the TOML library and its SUnit tests.

Metacello new
    baseline: 'TOML';
    repository: 'github://Gabriel-Darbord/pharo-toml:main/src';
    load: 'Tests'.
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
				package: 'TOML-Command' with: [ spec requires: #( 'TOML' ) ];
				package: 'TOML-Tests' with: [ spec requires: #( 'TOML' ) ];
				package: 'TOML-Command-Tests' with: [ spec requires: #( 'TOML-Command' ) ];
				group: 'default' with: #( 'TOML' );
				group: 'Command' with: #( 'TOML-Command' );
				group: 'Tests' with: #( 'TOML-Tests' 'TOML-Command-Tests' ) ]
]
