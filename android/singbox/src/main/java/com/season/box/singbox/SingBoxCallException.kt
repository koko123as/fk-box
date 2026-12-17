package com.season.box.singbox

/** A failure of the host's own, sent to Dart as [code] for it to word in the user's language. */
class SingBoxCallException(val code: String) : Exception(code)
