package helper

type DetailedError struct {
	Code    string `json:"code"`
	Field   string `json:"field,omitempty"`
	Details string `json:"details"`
}

type ResponseError struct {
	Status  bool           `json:"status"`
	Message string         `json:"message"`
	Error   *DetailedError `json:"error,omitempty"`
	Data    interface{}    `json:"data,omitempty"`
}

// Response is used for static shape of JSON return
type Response struct {
	Status  bool        `json:"status"`
	Message string      `json:"message"`
	Data    interface{} `json:"data"`
}

type Pagination struct {
	Page       int   `json:"page"`
	Limit      int   `json:"limit"`
	Total      int64 `json:"total"`
	TotalPages int   `json:"total_pages"`
}

type ResponsePagination struct {
	Status     bool        `json:"status"`
	Message    string      `json:"message"`
	Data       interface{} `json:"data"`
	Pagination Pagination  `json:"pagination"`
}

// EmptyObj is used when data should not be null in JSON
type EmptyObj struct{}

func BuildResponse(status bool, message string, data interface{}) Response {
	if data == nil {
		data = EmptyObj{}
	}
	return Response{Status: status, Message: message, Data: data}
}

func BuildResponsePagination(message string, data interface{}, page, limit int, total int64) ResponsePagination {
	pages := 0
	if limit > 0 {
		pages = int((total + int64(limit) - 1) / int64(limit))
	}
	return ResponsePagination{
		Status:     true,
		Message:    message,
		Data:       data,
		Pagination: Pagination{Page: page, Limit: limit, Total: total, TotalPages: pages},
	}
}

func BuildErrorResponse(message string, code string, field string, details string, data interface{}) ResponseError {
	if data == nil {
		data = EmptyObj{}
	}
	return ResponseError{
		Status:  false,
		Message: message,
		Error:   &DetailedError{Code: code, Field: field, Details: details},
		Data:    data,
	}
}
