-- Database: Restaurant Inspections Project

-- DROP DATABASE IF EXISTS "Restaurant Inspections Project";

CREATE DATABASE "Restaurant Inspections Project"
    WITH
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'Greek_Greece.1252'
    LC_CTYPE = 'Greek_Greece.1252'
    LOCALE_PROVIDER = 'libc'
    TABLESPACE = pg_default
    CONNECTION LIMIT = -1
    IS_TEMPLATE = False;

ALTER DATABASE "Restaurant Inspections Project"
    SET "DateStyle" TO 'MDY'