# DenimFlow

Production-intelligence system for a **simulated** Karachi denim jeans factory, covering PPC, IE, quality and alerts.
Built by an industry professional to show how floor data can flag shipment risk and efficiency losses early.

> All data is simulated. SAM values are estimates from typical 5-pocket bulletins, not time studies.

## Status
Week 1 of 8: database schema and master data ✅

## What's built so far
- **PostgreSQL 16 schema:** 8 master tables (buyers, styles, operations, machine types, lines, machines, operators, defect types) with foreign keys and CHECK constraints
- **Seed data:** 4 jean styles, a 35-operation 5-pocket bulletin (140 operations), 10 sewing lines, 332 machines, 368 operators and 24 defect codes, loaded in one re-runnable transaction
- **First insights**
  - Costing SAM vs IE SAM: relaxed style DF-RX01 is costed **14.1% above** its sewing SAM, because wash time was priced into sewing
  - Machine load: the single waistband machine carries 0.75 min per jean, which caps the line at about 80 jeans per hour. That's the bottleneck candidate.

## How to run
psql -U postgres -c "CREATE DATABASE denimflow;"
psql -U postgres -d denimflow -f sql/schema.sql
psql -U postgres -d denimflow -v ON_ERROR_STOP=1 -f sql/seed.sql
psql -U postgres -d denimflow -P pager=off -f sql/check_seed.sql

## Roadmap
Data generator → PPC and ship-date forecast → line balancing → WhatsApp message parser + alerts → DHU / wash RFT / AQL → dashboard and 8 AM report