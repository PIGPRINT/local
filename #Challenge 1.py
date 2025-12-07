#Challenge 1
#Username Formatter
#Write a program that asks the user for their full name and then prints a clean, formatted username.
#Ask the user: "Enter your full name: "
#Take the input (e.g. " Laxman devKota ")
#Clean and format it into a nice username using only string methods
#Print: Your username is: laxman_devkota
#Rules for formatting the username
#Convert everything to lowercase
#Remove extra spaces(before, after)
#Replace any remaining spaces with a single underscore

#name=input('Enter your full name: ').lower().strip()
#result=name.split()
#print('_'.join(result))

#Challenge 2
#Secret Code Converter
#Ask user: Enter your secret password:
#All letters → lowercase
#a → @
#e → 3
#i → !
#o → 0
#s → $
#Add "0##9" at the end
#For example:
#Enter your secret password: Passion
#Yoursecret agent code: p@$$!0n0##9

#pw=input('Enter your password: ').lower().strip()
#result=pw.maketrans('aeios','@3!0$')
#print(pw.translate(result)+'0##9')

#Challenge 3
#Email Username Extractor
#Ask the user for their full email → extract and clean just the username part.
#Example
#Enter your email: laxman.kc123@gmail.com
#Your username: laxmankc123


#mail=input('Enter your email: ').lower().strip()
#result=mail.split('@')
#print(result[0])

#Challenge 4
#Phone Number Formatter
#Clean and format messy phone numbers into standard format.
#For example
#Enter phone number: +977 9849-241-223
#Your clean number: +9779849241223
#Ask user to enter phone number:
#Remove ALL these characters: spaces, -, (, ), + (except keep + only if it's at the start!)
#Final output: clean digits, keep + only if it was first

#num=input('Enter your phone number')
#plus=""
#if num.startswith("+"):
#    plus="+"
#result=num.replace("+","").replace(" ","").replace("-","").replace("(","").replace(")","")
#print(plus+result)

#Challenge 5
#Title Case Name Formatter
#Ask user for their full name → format it properly like a title (e.g. "johN cENa" → "John Cena")
#Convert to Title Case: first letter of each word uppercase, rest lowercase

#num=input('Enter your name').strip().title()
#print(num)

#Challenge 6
#Reverse Words
#Reverse the order of words in a sentence, but convert each word’s first letters in capital.
#Enter sentence: I love south indian movies
#Reversed: Movies Indian South Love I

s=input("Enter sentence: ").strip().lower().split()
rev=s[::-1]
cap=[w.capitalize() for w in rev]
print(" ".join(cap))