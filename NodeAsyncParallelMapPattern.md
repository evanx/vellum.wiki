
When you have an `array` of items which you want to "map"  to an array of tasks, when you want to run in parallel, and finally process the results when all tasks are complete:

```javascript
async.parallel(lodash(array).map(function(item) { 
   return function(callback) { // create a task with item
   ... // some processing on item
   something(..., function(err, result) { // some async call
         if (err) { // task failed  
            callback(err);
         } else { // success
            callback(null, result);
         }
      });
   }).value(), function(err, results) {
      if (err) {
         // a task failed
      } else {
         // yay, all tasks executed ok
      }
});
```
