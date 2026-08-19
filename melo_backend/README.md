# MELO Backend Service

FastAPI backend service for the MELO personal music application.

## Development Setup

1. **Virtual Environment**:
   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   ```

2. **Install Dependencies**:
   ```powershell
   pip install -r requirements.txt
   ```

3. **Run Application**:
   ```powershell
   uvicorn app.main:app --reload
   ```

4. **Run Tests**:
   ```powershell
   pytest
   ```
