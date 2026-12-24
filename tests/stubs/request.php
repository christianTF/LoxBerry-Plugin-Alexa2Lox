<?php
// Makes the commandline arguments available as URL parameters: php tts.php device=... text=...

foreach( array_slice( $_SERVER['argv'], 1 ) as $arg ) {
	list( $param, $value ) = explode( '=', $arg, 2 );
	$_GET[$param] = $value;
}
