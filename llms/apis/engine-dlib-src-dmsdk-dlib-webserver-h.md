# WebServer

**Namespace:** `dmWebServer`
**Language:** C++
**Type:** Defold C++
**File:** `webserver.h`
**Source:** `engine/dlib/src/dmsdk/dlib/webserver.h`
**Include:** `dmsdk/dlib/webserver.h`

Simple high-level single-threaded Web server based on dmHttpServer
The web-server has a handler concept similar to servlets in Java

## API

### AddHandler
*Type:* FUNCTION
Requests use the handler with the longest matching prefix, regardless of
registration order. A handler registered at "/" serves as a fallback.
Equivalent to calling the four-argument overload with openapi_json set to 0.

**Parameters**

- `server` (HServer) - Server handle
- `prefix` (const char*) - Location prefix for which locations this handler should handle
- `handler_params` (HandlerParams) - Handler parameters

**Returns**

- `return` (Result) - RESULT_OK on success

### AddHandler
*Type:* FUNCTION
Requests use the handler with the longest matching prefix, regardless of
registration order. A handler registered at "/" serves as a fallback.
Pass 0 to register without documenting the handler. Otherwise, the OpenAPI
JSON is a non-empty Paths Object describing the paths and methods
served by this handler. Each path must start with the handler's prefix and
must not already be documented by another handler. Schemas should be inline
or use references to paths in the resulting document.
The server retains the JSON pointer without copying it. Keep the string
unchanged and valid until the handler is removed or the server is deleted;
a static const char array is recommended.
Equivalent to calling the five-argument overload with flags set to 0.

**Parameters**

- `server` (HServer) - Server handle
- `prefix` (const char*) - Location prefix for which locations this handler should handle
- `handler_params` (HandlerParams) - Handler parameters
- `openapi_json` (const char*) - OpenAPI 3.0.3 Paths Object encoded as a JSON string, or 0 to omit metadata

**Returns**

- `return` (Result) - RESULT_OK on success, RESULT_ERROR_INVAL for invalid or conflicting metadata

### AddHandler
*Type:* FUNCTION
Flags are a bitwise combination of HandlerFlags; 0 preserves prefix matching
and leaves method and body handling to the callback. Among matching handlers,
the longest prefix wins. Method and body constraints are then checked before
invoking its callback; rejected requests do not fall back to another handler.
Body rejection takes precedence over method rejection. These errors use
application/json with an error object containing code and message fields.
Rejected requests with a body close the connection without waiting for the upload.
OpenAPI metadata has the same format and lifetime as in the four-argument overload.

**Parameters**

- `server` (HServer) - Server handle
- `prefix` (const char*) - Location prefix, or exact path with MATCH_EXACT_PATH
- `handler_params` (HandlerParams) - Handler parameters
- `openapi_json` (const char*) - OpenAPI 3.0.3 Paths Object encoded as a JSON string, or 0 to omit metadata
- `flags` (uint32_t) - Bitwise combination of HandlerFlags

**Returns**

- `return` (Result) - RESULT_OK on success, RESULT_ERROR_INVAL for invalid or conflicting metadata

### GetHeader
*Type:* FUNCTION
Get http header value for key, ignoring ASCII case in the header name

**Parameters**

- `request` (Request*) - Request
- `name` (const char*) - Header key

**Returns**

- `return` (const char*) - Header value. NULL if the key doesn't exists

### Handler
*Type:* TYPEDEF
Web request handler callback

**Parameters**

- `user_data` (void*) - User  data
- `request` (Request*) - Request

**Returns**

- `return` (void)

### HandlerFlags
*Type:* ENUM
optional handler constraints

**Members**

- `MATCH_EXACT_PATH` - Match the entire path, ignoring the query string. The request resource retains the query string.
- `GET_ONLY` - Reject methods other than GET with status 405 and Allow: GET.
- `NO_REQUEST_BODY` - Reject non-empty request bodies with status 400 and close the connection without waiting for the upload.

### HandlerParams
*Type:* STRUCT
handler parameters

**Members**

- `m_UserData` (void*) - The user data
- `m_Handler` (Handler) - The callback

### HServer
*Type:* TYPEDEF
web server handle

### Receive
*Type:* FUNCTION
Receive data

**Parameters**

- `request` (Request*) - Request
- `buffer` (void*) - Data buffer to receive to
- `buffer_size` (uint32_t) - Buffer size
- `received_bytes` (uint32_t*) - Number of bytes received

**Returns**

- `return` (Result) - RESULT_OK on success

### RemoveHandler
*Type:* FUNCTION
Remove handle

**Parameters**

- `server` (HServer) - Server handle
- `prefix` (const char*) - Prefix for handle to remove

**Returns**

- `return` (Result) - RESULT_OK on success

### Request
*Type:* STRUCT
web server request

**Members**

- `m_Method` (const char*) - Request method
- `m_Method` (const char*) - Request resource
- `m_Method` (const char*) - Content-Length header
- `m_Method` (const char*) - Internal data

### Result
*Type:* ENUM
result codes

**Members**

- `RESULT_OK`
- `RESULT_SOCKET_ERROR`
- `RESULT_INVALID_REQUEST`
- `RESULT_ERROR_INVAL`
- `RESULT_HANDLER_ALREADY_REGISTRED`
- `RESULT_HANDLER_NOT_REGISTRED`
- `RESULT_TRY_AGAIN`
- `RESULT_INTERNAL_ERROR`
- `RESULT_UNKNOWN`

### Send
*Type:* FUNCTION
Copies data into an owned response sent asynchronously after the handler returns.
Socket errors are handled by the server; RESULT_OK means the data was queued.

**Parameters**

- `request` (Request) - Request handle
- `data` (void*) - Data to send
- `data_length` (uint32_t) - Data-lenght to send

**Returns**

- `return` (Result) - RESULT_OK on success

### SendAttribute
*Type:* FUNCTION
Sends a header attribute

**Parameters**

- `request` (Request*) - Request
- `key` (const char*) - the header name
- `value` (const char*) - the header value

**Returns**

- `return` (Result) - RESULT_OK on success

### SetStatusCode
*Type:* FUNCTION
Set response status code.

**Notes**

- Only valid to invoke before #Send is invoked

**Parameters**

- `request` (Request*) - Request
- `status_code` (int) - Status code to set

**Returns**

- `return` (Result) - RESULT_OK on success

### WEBSERVER_CONTEXT_NAME
*Type:* CONSTANT
Name used when registering the web server with the engine context registry.
