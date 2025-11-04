{% macro date_part(datepart, date) -%}
    {{ adapter.dispatch("date_part", "dbt_date")(datepart, date) }}
{%- endmacro %}

{% macro default__date_part(datepart, date) -%}
    date_part('{{ datepart }}', {{ date }})
{%- endmacro %}

{% macro bigquery__date_part(datepart, date) -%}
    extract({{ datepart }} from {{ date }})
{%- endmacro %}

{% macro trino__date_part(datepart, date) -%}
    extract({{ datepart }} from {{ date }})
{%- endmacro %}

{% macro exasol__date_part(datepart, date) -%}
    {%- if datepart == 'quarter' -%}
        cast(to_char({{ date }}, 'Q') as {{ dbt.type_int() }})
    {%- else -%}
        extract({{ datepart }} from {{ date }})
    {%- endif -%}
{%- endmacro %}
