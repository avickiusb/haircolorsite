---
title: "About HairColorConvert"
description: "Who runs HairColorConvert, why it exists, and how we source cross-brand hair color data."
---
HairColorConvert is an independent cross-reference tool for professional hair color. We compile shade data from manufacturer charts, verify tone classifications against each brand's own published specifications, and publish chemistry warnings for every cross-brand conversion.

## Why this exists

Existing hair color charts are static manufacturer PDFs that lock you into a single brand's proprietary numbering system. Wella uses `/`, L'Oréal uses `.`, Schwarzkopf uses `-`, Redken uses letters. Finding the equivalent of one specific shade in another brand requires manual cross-referencing across multiple PDFs.

We solve that problem. Search any shade in any brand, see its verified equivalents in every other line, with the exact warnings you need to substitute safely.

## How we source data

Every shade in our database comes from a manufacturer's published chart. We do not scrape retailer descriptions or infer shades from product photos. The 37 product lines currently in our database were extracted from official chart PDFs and cross-verified against the manufacturer's own tone classification system.

For each shade we track:
- Level (1–10 universal system)
- Primary tone (verified against manufacturer's reflect classification)
- Secondary tone (when present)
- Base pigment (the neutralizer, when applicable)
- Formula type (permanent, demi, semi)
- Mixing ratio and developer (from manufacturer specs)
- Grey coverage (flag for NN-series and 00-series shades)

## Confidence levels

Every shade is flagged HIGH or MEDIUM confidence based on whether our parsed tone matches the manufacturer's own classification. HIGH-confidence shades have reliable cross-references. MEDIUM-confidence shades ("Under review") may need manual verification before substitution — always strand-test.

## Editorial independence

HairColorConvert is not affiliated with any hair color brand. We don't sell hair products directly. Affiliate links to Amazon, Sally Beauty, and similar retailers are disclosed on every page and never influence our recommendations.

## Corrections

Found an error? Every page links to our editorial policy and contact form. We correct errors promptly and log corrections in the changelog.