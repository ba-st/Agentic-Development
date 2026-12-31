"Prepare the pristine Pharo image. Dockerfile runs this and saves the image, so
every working image copied from it starts out like this."

| dialog |

"Share Iceberg's clones between images. Both settings are class variables, so
saving the image keeps them. Pharo 14 puts shared clones right in the home
directory unless told otherwise, and docker-compose.yml mounts repos/ here:
anywhere else, a container rebuild would lose them."
IceLibgitRepository
	shareRepositoriesBetweenImages: true;
	sharedRepositoriesLocationString: '/home/node/iceberg'.

"Loading a package that has changes in the image signals this warning, and
Pharo 14 answers it with a dialog, even headless, so `metacello install` waits
forever. Every project that updates the Zinc bundled in Pharo hits it. Load the
package when headless, and keep the dialog in the IDE.
See https://github.com/pharo-project/pharo/issues/2233"
dialog := ( MCMergeOrLoadWarning >> #defaultAction ) sourceCode.
( dialog beginsWith: 'defaultAction' ) ifFalse: [
	self error: 'Cannot patch MCMergeOrLoadWarning>>#defaultAction, it has changed' ].
MCMergeOrLoadWarning
	compile: 'defaultAction

	Smalltalk isInteractive ifFalse: [ ^ true ].
' , ( dialog allButFirst: 'defaultAction' size )
	classified: ( MCMergeOrLoadWarning >> #defaultAction ) protocolName.
