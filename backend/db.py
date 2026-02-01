from sqlmodel import create_engine, Session
from contextlib import contextmanager
from .settings import DATABASE_URL

engine = create_engine(DATABASE_URL, echo=False, connect_args={"check_same_thread": False})

# Dependency for FastAPI
def get_engine():
    return engine

def get_session():
    with Session(engine) as session:
        yield session
