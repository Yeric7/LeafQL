# Nothing should load automatically

<script>console.log("unexpected")</script>

<style>body { display: none }</style>

![Remote pixel](https://example.invalid/pixel.png)
![Outside](../../private.png)
![Local](file:///tmp/example.png)

[Local link](file:///tmp/example.txt)
[Web link only on click](https://example.invalid/)
[Script](javascript:alert%281%29)
[Data](data:text/html,hello)
[Network path](//example.invalid/test)
[Custom scheme](sample-app://open)

```html
</code><img src="https://example.invalid/fence.png">
```

This last paragraph must still be visible.
