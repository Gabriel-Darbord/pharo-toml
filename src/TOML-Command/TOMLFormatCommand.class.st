"
I add the toml-format command to the command line of the image:

pharo Pharo.image toml-format --check Cargo.toml

I pass all arguments to a TOMLFormatTask and exit with its status.
"
Class {
	#name : 'TOMLFormatCommand',
	#superclass : 'ClapPharoApplication',
	#category : 'TOML-Command',
	#package : 'TOML-Command'
}

{ #category : 'command line' }
TOMLFormatCommand class >> commandSpecification [

	<commandline>
	^ (ClapCommandSpec id: #'toml-format')
		  description: 'Check or change the layout of TOML files';
		  commandClass: self;
		  addPositional: ((TOMLRawArguments id: #ARGUMENTS)
				   description: 'Options and files. Use --help to list the options';
				   multiple: true;
				   defaultValue: [ #(  ) ];
				   yourself);
		  yourself
]

{ #category : 'execution' }
TOMLFormatCommand >> execute [

	| task |
	task := TOMLFormatTask new.
	task
		arguments: self rawArguments
		in: context binaryStdin
		out: context binaryStdout
		err: context binaryStderr.
	context exit: task run
]

{ #category : 'accessing' }
TOMLFormatCommand >> rawArguments [
	"Clap finds no positional when there is no argument."

	^ [ (self positional: #ARGUMENTS) asArray ]
		  on: NotFound
		  do: [ #(  ) ]
]
