{% macro exasol__get_intervals_between(start_date, end_date, datepart) -%}
    {%- call statement("get_intervals_between", fetch_result=True) %}
        {%- if datepart == 'week' -%}
            {# Exasol's datediff doesn't support 'week', so calculate days and divide by 7 #}
            select floor({{ dbt.datediff(start_date, end_date, 'day') }} / 7)
        {%- else -%}
            select {{ dbt.datediff(start_date, end_date, datepart) }}
        {%- endif -%}
    {%- endcall -%}

    {%- set value_list = load_result("get_intervals_between") -%}

    {%- if value_list and value_list["data"] -%}
        {%- set values = value_list["data"] | map(attribute=0) | list %}
        {{ return(values[0]) }}
    {%- else -%}
        {{ return(1) }}
    {%- endif -%}
{%- endmacro %}

{% macro exasol__get_base_dates(start_date, end_date, n_dateparts, datepart) %}

    {%- if start_date and end_date -%}
        {# For Exasol, cast date string to DATE first, then to TIMESTAMP #}
        {%- set start_date = (
            "cast(cast('" ~ start_date ~ "' as date) as " ~ dbt.type_timestamp() ~ ")"
        ) -%}
        {%- set end_date = (
            "cast(cast('" ~ end_date ~ "' as date) as " ~ dbt.type_timestamp() ~ ")"
        ) -%}

    {%- elif n_dateparts and datepart -%}

        {%- set start_date = dbt.dateadd(
            datepart, -1 * n_dateparts, dbt_date.today()
        ) -%}
        {%- set end_date = dbt_date.tomorrow() -%}
    {%- endif -%}

    with
        date_spine as (

            {{
                dbt_date.date_spine(
                    datepart=datepart,
                    start_date=start_date,
                    end_date=end_date,
                )
            }}

        )
    select
        cast(d.date_{{ datepart }} as {{ dbt.type_timestamp() }}) as date_{{ datepart }}
    from date_spine d
{% endmacro %}
