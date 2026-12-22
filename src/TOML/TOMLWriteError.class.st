"
The value cannot be represented in TOML. The message includes its path.

TOMLWriter write: (Dictionary new at: 'port' put: nil; yourself).
"
Class {
	#name : 'TOMLWriteError',
	#superclass : 'Error',
	#category : 'TOML',
	#package : 'TOML'
}
