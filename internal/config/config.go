package config

import (
	"errors"
	"os"

	"github.com/joho/godotenv"
)

type Config struct {
	DatabaseURL string
	PORT        string
	JWTSecret   string
}

func LoadConfig() (*Config, error) {
	err := godotenv.Load("/Users/manasagarwal/Documents/go/valet_clone/.env")
	if err != nil && !errors.Is(err, os.ErrNotExist) {
		return nil, err
	}

	var config *Config = &Config{
		DatabaseURL: "postgresql://neondb_owner:npg_zFBU9ysm1Lai@ep-aged-frost-brv25zdb-pooler.c-6.ap-southeast-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require",
		PORT:        os.Getenv("PORT"),
		JWTSecret:   "",
		// DatabaseURL: os.Getenv("DATABASE_URL"),
		// PORT:        os.Getenv("PORT"),
		// JWTSecret:   os.Getenv("JWT_SECRET"),
	}

	return config, nil
}
