# Search a connected paper library

Use these examples when the session offers the corresponding library methods. Check the argument names the host exposes. If its held-text search only offers a basic query, use the paper index for sorting and paging, then open the selected works. For a known paper, resolve its identifier and open the relevant pages directly.

## Search for older and newer work

For a survey, start with relevance across all years. Then run separate queries for earlier work and recent first postings. The dates below illustrate a search for the origins and recent uses of the sumcheck protocol. Choose bounds that fit the question.

```python
find_papers(query="sum-check protocol", date_to="2000", sort="cited", limit=100, brief=True)
find_papers(query="sumcheck protocol", since="6 months", sort="newest", limit=100, brief=True)
```

Follow references from an influential paper back to the original statement. Check that a highly cited result addresses the question. Keep recent papers with few citations in the screening set. A separate one- or two-year search ordered by `cited_per_year` can surface work gaining attention. OpenAlex citations and the count of held papers citing a work measure different populations. Judge the contribution by reading the paper.

Both methods filter by first posting. The displayed revision date identifies a later version. Give a relative `since` or inclusive bounds with `date_from`, `date_to`, or both. Each bound accepts `YYYY`, `YYYY-MM` or `YYYY-MM-DD`. Supply at most one of `since` and `date_from`. A month-only date is compared at month precision. A year-only date drops out of a month- or day-bounded search. If the host only exposes `year_from` and `year_to`, retrieve the covering years and check candidates' first-posting dates individually.

## Retrieve more results

- **Find works across indexes.** `find_papers` includes the library and outside indexes. Use `held_only=True` when the question concerns holdings. For a broad screen, `brief=True` makes a larger page practical. The limit is up to 500 works per call. Repeat the query, filters and ordering with the next `offset` to page. A `find_papers` search ID resumes a search whose outside indexes were still answering.
- **Find evidence in held texts.** `search_library` groups by paper by default, with up to three matching passages per work. Use `group="passages"` for flat passage results. Its header distinguishes the on-topic set from all matches. Use the counts for the whole set to see which years, kinds and topics are represented. A page holds up to 50 results.

```python
search_library(query="sumcheck protocol", group="papers", limit=50)
search_library(search_id=saved_id, sort="relevance", offset=next_offset, limit=50)
search_library(search_id=saved_id, sort="cited", offset=0, limit=50)
```

Use the ID and next offset printed in the reply. Keep the same sort while paging. Start at zero to try another order on the same set. To change dates, terms, grouping, reading list (`project`) or tags (`paper_kind`, `topic`), issue a fresh query without the ID. The kept set can reach about 500 papers. If it fills or an expected work is missing, search narrower periods or alternate terminology. A strict tag filter can miss newly indexed papers awaiting classification.

Merge duplicate editions by identifier and keep the revision inspected. Marked bibliography entries are excluded from the evidence used to rank held texts. Use `paper_references` to trace a citation and `read_paper` to check the result on its page. For a coverage claim, record the queries, windows, sources, sort order, depth reached and gaps.
