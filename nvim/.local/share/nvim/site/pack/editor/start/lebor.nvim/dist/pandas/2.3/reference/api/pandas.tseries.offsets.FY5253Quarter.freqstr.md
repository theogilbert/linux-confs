[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Date offsets](../offset_frequency.md) » pandas.tseries.offsets.FY5253Quarter.freqstr

# pandas.tseries.offsets.FY5253Quarter.freqstr

## `FY5253Quarter.freqstr`

Return a string representing the frequency.

**Examples**

```python
>>> pd.DateOffset(5).freqstr
'<5 * DateOffsets>'
```

```python
>>> pd.offsets.BusinessHour(2).freqstr
'2bh'
```

```python
>>> pd.offsets.Nano().freqstr
'ns'
```

```python
>>> pd.offsets.Nano(-3).freqstr
'-3ns'
```
