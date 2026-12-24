"
I match every argument, also those that start with a dash. TOMLFormatTask reads them. Clap does not accept an option twice, and it exits with status 1 for an unknown one.

(TOMLRawArguments id: #ARGUMENTS) canMatchWith: '--check'. ""true""
"
Class {
	#name : 'TOMLRawArguments',
	#superclass : 'ClapPositional',
	#category : 'TOML-Command',
	#package : 'TOML-Command'
}

{ #category : 'matching - testing' }
TOMLRawArguments >> canMatchWith: word [

	^ true
]
