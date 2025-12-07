num=[1,2,3,4,5]
num.insert(0,num.pop(num[2]))
print(num)

tuple=(1)
#tuple ma define hane pachi change hanna mildaina
#convert the integer into string inly 4
tuple=1,2,3,4,5
num1= list(tuple)
num1.pop(3)
num1.insert(3,'4')
print(num1)

set1={1,2,3,4}
set2={4,5,6}
result=set1.intersection(set2)
print(result)

# difference symmetric_difference isdisjoint issubset
set1={1,2,3,4}
set2={4,5,6}
result=set1.difference(set2)
result=set1.symmetric_difference(set2)
result=set1.isdisjoint(set2)
result=set1.issubset(set2)