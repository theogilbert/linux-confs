[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Extensions

# Extensions

These are primarily intended for library authors looking to extend pandas objects.

| [`api.extensions.register_extension_dtype`](api/pandas.api.extensions.register_extension_dtype.md#pandas.api.extensions.register_extension_dtype)(cls) | Register an ExtensionType with pandas as class decorator. |
| --- | --- |
| [`api.extensions.register_dataframe_accessor`](api/pandas.api.extensions.register_dataframe_accessor.md#pandas.api.extensions.register_dataframe_accessor)(name) | Register a custom accessor on DataFrame objects. |
| [`api.extensions.register_series_accessor`](api/pandas.api.extensions.register_series_accessor.md#pandas.api.extensions.register_series_accessor)(name) | Register a custom accessor on Series objects. |
| [`api.extensions.register_index_accessor`](api/pandas.api.extensions.register_index_accessor.md#pandas.api.extensions.register_index_accessor)(name) | Register a custom accessor on Index objects. |
| [`api.extensions.ExtensionDtype`](api/pandas.api.extensions.ExtensionDtype.md#pandas.api.extensions.ExtensionDtype)() | A custom data type, to be paired with an ExtensionArray. |

| [`api.extensions.ExtensionArray`](api/pandas.api.extensions.ExtensionArray.md#pandas.api.extensions.ExtensionArray)() | Abstract base class for custom 1-D array types. |
| --- | --- |
| [`arrays.NumpyExtensionArray`](api/pandas.arrays.NumpyExtensionArray.md#pandas.arrays.NumpyExtensionArray)(values\[, copy\]) | A pandas ExtensionArray for NumPy data. |

Additionally, we have some utility methods for ensuring your object behaves correctly.

| [`api.indexers.check_array_indexer`](api/pandas.api.indexers.check_array_indexer.md#pandas.api.indexers.check_array_indexer)(array, indexer) | Check if *indexer* is a valid array indexer for *array*. |
| --- | --- |

The sentinel `pandas.api.extensions.no_default` is used as the default value in some methods. Use an `is` comparison to check if the user provides a non-default value.
