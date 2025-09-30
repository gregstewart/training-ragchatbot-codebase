# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Development Commands

### Starting the Application
```bash
./run.sh
```
Starts the FastAPI server on port 8000 with auto-reload. Requires `ANTHROPIC_API_KEY` in `.env` file.

Manual start:
```bash
cd backend && uv run uvicorn app:app --reload --port 8000
```

### Dependency Management
```bash
uv sync              # Install all dependencies from uv.lock
```

### Environment Setup
Required `.env` file in root:
```
ANTHROPIC_API_KEY=your_api_key_here
```

## Architecture Overview

### RAG Pipeline Flow
1. **Document Ingestion** (`document_processor.py`):
   - Parses course documents with structured format (Course Title, Course Link, Instructor, Lessons)
   - Extracts lesson metadata and content
   - Chunks text into ~800 character segments with 100 character overlap
   - Adds contextual prefixes to chunks (e.g., "Course X Lesson Y content: ...")

2. **Vector Storage** (`vector_store.py`):
   - Two ChromaDB collections: `course_catalog` (metadata) and `course_content` (chunks)
   - Uses `all-MiniLM-L6-v2` sentence transformer for embeddings
   - Semantic course name resolution: partial course names matched via vector search
   - Supports filtering by course title and lesson number

3. **Tool-Based Search** (`search_tools.py`):
   - Claude uses `search_course_content` tool for queries
   - Tool manager handles registration, execution, and source tracking
   - Results formatted with course/lesson context headers

4. **AI Generation** (`ai_generator.py`):
   - Claude Sonnet 4 with tool calling (auto mode)
   - System prompt emphasizes: one search per query max, no meta-commentary, brief responses
   - Handles tool execution loop: initial request → tool execution → final response

5. **Orchestration** (`rag_system.py`):
   - Coordinates all components
   - Manages session history (last 2 exchanges via `session_manager.py`)
   - Routes queries through AI with tool access

### Key Design Patterns

**Two-Collection Strategy**: Course metadata stored separately from content chunks for efficient course resolution before content search.

**Context-Aware Chunking**: Chunks prefixed with course/lesson info to maintain context in vector search results.

**Tool-First Architecture**: Claude decides when to search rather than always searching. Supports general knowledge questions without tool use.

**Source Tracking**: `CourseSearchTool.last_sources` tracks what was searched, returned to frontend via `ToolManager.get_last_sources()`.

## Configuration (`config.py`)

Key settings:
- `CHUNK_SIZE`: 800 characters
- `CHUNK_OVERLAP`: 100 characters
- `MAX_RESULTS`: 5 search results per query
- `MAX_HISTORY`: 2 conversation exchanges
- `ANTHROPIC_MODEL`: claude-sonnet-4-20250514
- `CHROMA_PATH`: ./chroma_db

## Data Model (`models.py`)

```python
Course(title, instructor, course_link, lessons=[])
Lesson(lesson_number, title, lesson_link)
CourseChunk(content, course_title, lesson_number, chunk_index)
```

## Document Format

Course documents in `docs/` must follow:
```
Course Title: [title]
Course Link: [url]
Course Instructor: [instructor]

Lesson [N]: [lesson title]
Lesson Link: [url]
[lesson content]
```

## API Endpoints (`app.py`)

- `POST /api/query`: Process user query with RAG system
  - Request: `{query: str, session_id?: str}`
  - Response: `{answer: str, sources: list[str], session_id: str}`

- `GET /api/courses`: Get course statistics
  - Response: `{total_courses: int, course_titles: list[str]}`

## Startup Behavior

On server startup (`@app.on_event("startup")`):
- Loads all documents from `../docs`
- Skips courses already in ChromaDB (checks existing titles)
- Uses `clear_existing=False` to preserve existing data across restarts
- Always use uv instead of pip to run the server and update dependencies
- Code should use American English spelling (e.g., "color", "initialize"). All
  documentation files (*.md, docstrings, comments) should use British English spelling (e.g., 
  "colour", "initialise").