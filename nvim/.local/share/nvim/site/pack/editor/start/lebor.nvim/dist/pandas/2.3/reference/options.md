[pandas 2.3.3 documentation](../index.md) » [API reference](index.md) » Options and settings

# Options and settings

API for configuring global behavior. See [the User Guide](../user_guide/options.md#options) for more.

## Working with options

| [`describe_option`](api/pandas.describe_option.md#pandas.describe_option)(pat\[, \_print_desc\]) | Prints the description for one or more registered options. |
| --- | --- |
| [`reset_option`](api/pandas.reset_option.md#pandas.reset_option)(pat) | Reset one or more options to their default value. |
| [`get_option`](api/pandas.get_option.md#pandas.get_option)(pat) | Retrieves the value of the specified option. |
| [`set_option`](api/pandas.set_option.md#pandas.set_option)(pat, value) | Sets the value of the specified option. |
| [`option_context`](api/pandas.option_context.md#pandas.option_context)(\*args) | Context manager to temporarily set options in the *with* statement context. |

## Numeric formatting

| [`set_eng_float_format`](api/pandas.set_eng_float_format.md#pandas.set_eng_float_format)(\[accuracy, use_eng_prefix\]) | Format float representation in DataFrame with SI notation. |
| --- | --- |
