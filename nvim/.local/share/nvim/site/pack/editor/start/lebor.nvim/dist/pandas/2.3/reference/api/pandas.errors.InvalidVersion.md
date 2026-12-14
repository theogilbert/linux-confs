[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Testing](../testing.md) » pandas.errors.InvalidVersion

# pandas.errors.InvalidVersion

## `exception pandas.errors.InvalidVersion`

An invalid version was found, users should refer to PEP 440.

**Examples**

```python
>>> pd.util.version.Version('1.')
Traceback (most recent call last):
InvalidVersion: Invalid version: '1.'
```
