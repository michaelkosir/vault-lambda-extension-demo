package main

import (
	"context"
	"encoding/json"
	"log"
	"os"

	"github.com/aws/aws-lambda-go/lambda"
	vault "github.com/hashicorp/vault/api"
)

var v *vault.Client

func init() {
	cfg := vault.DefaultConfig()

	var err error
	v, err = vault.NewClient(cfg)
	if err != nil {
		log.Fatalf("Failed to initialize Vault client: %v", err)
	}
}

// Extension will only write to disk once per execution environment
// rather than once per function invocation
//
// Lambda Best Practice:
// avoid writing secrets to disk where possible,
// and exclusively consume secrets via the proxy server
func ReadSecrets(path string) (*vault.Secret, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}

	s := &vault.Secret{}
	if err := json.Unmarshal(b, s); err != nil {
		return nil, err
	}
	return s, nil
}

// The proxy server will not perform any additional processing
// with returned secrets such as automatic lease renewal.
//
// The proxy server's own Vault auth token is the only thing
// that gets automatically refreshed.
func GetSecrets(engine, path string) (*vault.KVSecret, error) {
	ctx := context.Background()
	secret, err := v.KVv2(engine).Get(ctx, path)
	if err != nil {
		return nil, err
	}
	return secret, nil
}

func handleRequest(ctx context.Context, event json.RawMessage) error {
	log.Println("Starting Lambda function")

	// File Mode
	// Extension writes secret to disk
	// Function reads it from disk
	file, err := ReadSecrets("/tmp/vault/secret.json")
	if err != nil {
		log.Printf("[file] Error reading secrets: %v", err)
		return err
	}
	log.Printf("[file] Successfully read secrets: %+v", file)

	// Proxy Mode
	// Extension hosts a local proxy server
	// Function makes a request to the local proxy server
	proxy, err := GetSecrets("kv", "path/to/secret")
	if err != nil {
		log.Printf("[proxy] Error reading secrets: %v", err)
		return err
	}
	log.Printf("[proxy] Successfully read secrets: %+v", proxy)

	log.Println("Stopping Lambda function")
	return nil
}

func main() {
	lambda.Start(handleRequest)
}
