"
One key part or one value that is not a collection, such as a string, a number or a date. A layout copies its characters and never writes them again.

((TOMLSyntaxReader parse: 'port = 0x50') children first) value start.
"
Class {
	#name : 'TOMLTokenNode',
	#superclass : 'TOMLSyntaxNode',
	#category : 'TOML-Syntax',
	#package : 'TOML',
	#tag : 'Syntax'
}
