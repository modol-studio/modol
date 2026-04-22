@tool
extends Node

## Logging utility for categorized console outputs.
## Provides formatted logging with levels: INFO, WARNING, and ERROR.
## Outputs are printed with color-coded BBCode for UI display and recorded for history access.

## Enumeration of log severity levels.
enum LogLevel {
	INFO,    ## General information logs
	ERROR,   ## Critical errors that disrupt flow
	WARNING  ## Non-critical issues that should be noted
}

## Template format for each log entry.
const FORMAT := '[{time}][{level}][{context}] - {message}'

## Color codes for each log level in BBCode.
const COLORS := {
	LogLevel.INFO   : '#ffffff',
	LogLevel.ERROR  : '#f21b3f',
	LogLevel.WARNING: '#fcf300'
}

const MAX_LOGS := 1000

## Stores plain log history as strings.
var logs := []

## Stores formatted BBCode log entries (e.g., for RichTextLabel display).
var log_rich := []

#region ____Internal utilities process methods____
## Internal method to construct and format log entries based on level.
## 
## Parameter:
## - level -> The log level (INFO, WARNING, ERROR)
## Return:
## - Dictionary with raw message and BBCode-formatted output.
func _get_log_message(level: LogLevel, ctx: String, message: String) -> Dictionary:
	var result := FORMAT.format({
		'time'   : Common.timestamp(),
		'level'  : LogLevel.keys()[level],
		'context': ctx.strip_edges(),
		'message': message.strip_edges(),
	})
	
	return {
		'message': result,
		'bbcode' : '[color=%s]%s[/color]' % [COLORS[level], result]
	}
	

func _verbose(level: LogLevel, collections: Dictionary) -> void:
	if 'bbcode' not in collections or 'message' not in collections:
		push_error('[Logging] Invalid verbose collections')
		return
	
	print_rich(collections.bbcode)
	
	match level:
		LogLevel.WARNING:
			push_warning(collections.message)
			print_stack()
		LogLevel.ERROR:
			push_error(collections.message)
			print_stack()

func _append_log(raw: String, rich: String):
	logs.append(raw)
	log_rich.append(rich)
	
	if logs.size() > MAX_LOGS:
		logs.pop_front()
		log_rich.pop_front()
#endregion

#region ____Api callable methods____
## Logs an informational message (white color).
##
## Parameter:
## - level -> parameter string message for information
func info(ctx: String, message: String) -> void:
	var response = _get_log_message(LogLevel.INFO, ctx, message)
	_verbose(LogLevel.INFO, response)
	_append_log(response.message, response.bbcode)

## Logs a warning message (yellow color) and outputs a warning with stack trace.
##
## Parameter:
## - level -> parameter string message for warning
func warning(ctx: String, message: String) -> void:
	var response = _get_log_message(LogLevel.WARNING, ctx, message)
	_verbose(LogLevel.WARNING, response)
	_append_log(response.message, response.bbcode)

## Logs an error message (red color) and outputs an error with stack trace.
##
## Parameter:
## - level -> parameter string message for error
func error(ctx: String, message: String) -> void:
	var response = _get_log_message(LogLevel.ERROR, ctx, message)
	_verbose(LogLevel.ERROR, response)
	_append_log(response.message, response.bbcode)
#endregion
