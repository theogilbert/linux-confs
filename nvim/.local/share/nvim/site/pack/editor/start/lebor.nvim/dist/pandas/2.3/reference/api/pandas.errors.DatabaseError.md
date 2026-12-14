[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.DatabaseError

# pandas.errors.DatabaseError

## `exception pandas.errors.DatabaseError`

Error is raised when executing sql with bad syntax or sql that throws an error.

**Examples**

```python
>>> from sqlite3 import connect
>>> conn = connect(':memory:')
>>> pd.read_sql('select * test', conn)
... # DatabaseError: Execution failed on sql 'test': near "test": syntax error
```
