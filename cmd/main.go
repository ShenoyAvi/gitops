package main

import (
	"fmt"
	"log"
	"net/http"
)

func newHandler() http.Handler {
	mux := http.NewServeMux()

	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "Hello from Kubernetes!")
	})

	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		fmt.Fprintln(w, "OK")
	})

	return mux
}

func main() {
	log.Println("Server listening on :8070")
	log.Fatal(http.ListenAndServe(":8070", newHandler()))
}
